import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:lane_store/lane_store.dart';

/// Creates a view model, offers it to the widgets below, and closes it when the
/// scope leaves the tree.
///
/// ```dart
/// class CounterScreen extends StatelessWidget {
///   const CounterScreen({super.key});
///
///   @override
///   Widget build(BuildContext context) => ViewModelScope(
///     create: () => CounterViewModel(),
///     source: (vm) => vm.count,
///     close: (vm) => vm.close(),
///     child: const CounterButton(),
///   );
/// }
///
/// class CounterButton extends StatelessWidget {
///   const CounterButton({super.key});
///
///   @override
///   Widget build(BuildContext context) => TextButton(
///     onPressed: () => context.read<CounterViewModel>().increment(),
///     child: Text('${context.select((int count) => count)}'),
///   );
/// }
/// ```
///
/// The scope keeps its view model when it is rebuilt, even with other
/// callbacks. To start over, for example when the screen switches to another
/// account, give the scope another [key].
///
/// The widgets below must not change the state in `initState`, `build` or
/// `dispose`. The scope listens to it, and Flutter refuses to rebuild the scope
/// at that point, as with [State.setState]. A load on a [Lane] may start in
/// `initState`, because its first change comes later.
final class ViewModelScope<VM extends Object, S> extends StatefulWidget {
  /// Creates a scope for the widgets in [child].
  const ViewModelScope({
    required this.create,
    required this.source,
    required this.close,
    required this.child,
    super.key,
  });

  /// Creates the view model. Called once, when the scope enters the tree.
  ///
  /// It must return a new view model, because the scope closes it in the end.
  /// It may already change the state, because the scope does not listen yet.
  final VM Function() create;

  /// Returns the state for [ScopeContext.select]. Called once, after [create].
  final Readable<S> Function(VM vm) source;

  /// Closes the view model. Called once, when the scope leaves the tree.
  ///
  /// The scope does not wait for the returned future, so a slow cleanup does
  /// not hold up the screen. An error in it goes to the current [Zone].
  final Future<void> Function(VM vm) close;

  /// The widgets that can use the view model.
  final Widget child;

  @override
  State<ViewModelScope<VM, S>> createState() => _ViewModelScopeState<VM, S>();
}

class _ViewModelScopeState<VM extends Object, S>
    extends State<ViewModelScope<VM, S>> {
  late final VM _viewModel;
  late final Readable<S> _source;
  late final void Function() _stopListening;

  @override
  void initState() {
    super.initState();
    _viewModel = widget.create();
    try {
      _source = widget.source(_viewModel);
      _stopListening = _source.listen(() => setState(() {}));
    } on Object {
      _close(); // Flutter does not call dispose after a failed initState.
      rethrow;
    }
  }

  @override
  void dispose() {
    // First, because the view model may still change its state in its close.
    unawaited(Future.sync(_stopListening));
    _close();
    super.dispose();
  }

  // An error thrown in dispose would keep Flutter from disposing other widgets.
  // Future.sync passes it to the zone instead, here and in dispose.
  void _close() => unawaited(Future.sync(() => widget.close(_viewModel)));

  @override
  Widget build(BuildContext context) => _InheritedViewModel(
    viewModel: _viewModel,
    child: _InheritedValue(value: _source.value, child: widget.child),
  );
}

/// Offers a plain value, such as the item of a list row, to the widgets below.
///
/// ```dart
/// ListView.builder(
///   itemCount: trades.length,
///   itemBuilder: (_, index) =>
///       ValueScope(value: trades[index], child: const TradeRow()),
/// )
/// ```
///
/// The widgets in the row read it with [ScopeContext.select], for example
/// `context.select((Trade trade) => trade.price)`. So the row needs no
/// parameter and can be `const`. It is not rebuilt together with the list, for
/// example after a new page. When its item changes, only the widgets that show
/// the changed part are rebuilt.
///
/// The value also stays with a row that is dragged in a [ReorderableList].
/// Flutter shows that row in an overlay, which is not below the
/// [ViewModelScope] of the screen.
///
/// The value must be immutable, like the state of a [Store]. It is found by its
/// type, so it needs one of its own: a `Trade`, not a `String`.
final class ValueScope<T> extends StatelessWidget {
  /// Creates a scope that offers [value] to the widgets in [child].
  const ValueScope({required this.value, required this.child, super.key});

  /// The value for [ScopeContext.select].
  final T value;

  /// The widgets that can read the value.
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      _InheritedValue(value: value, child: child);
}

/// Finds what the scopes above a widget offer.
///
/// What a scope offers is found by its exact type. If several scopes offer the
/// same type, the nearest one wins.
extension ScopeContext on BuildContext {
  /// Returns the view model of a [ViewModelScope], to call its methods.
  ///
  /// ```dart
  /// onPressed: () => context.read<CounterViewModel>().increment(),
  /// ```
  ///
  /// The widget does not hear about changes of the state. To show the state,
  /// use [select].
  VM read<VM extends Object>() {
    final scope = getInheritedWidgetOfExactType<_InheritedViewModel<VM>>();
    if (scope == null) throw _notFound(VM);
    return scope.viewModel;
  }

  /// Returns a part of the state, and rebuilds this widget when that part
  /// changes.
  ///
  /// ```dart
  /// final price = context.select((MarketState state) => state.prices[symbol]);
  /// ```
  ///
  /// The type of the parameter decides what is read: the state of a
  /// [ViewModelScope], or the value of a [ValueScope].
  ///
  /// The [selector] is called again after every change of the state, so it must
  /// be fast and have no side effects. Its results are compared with `==`. So
  /// return a field, or a record of several fields, but not a new list, which
  /// never equals the last one.
  ///
  /// This works only in the `build` method of the widget that the context
  /// belongs to, where it can be called several times. In a callback, such as
  /// `onPressed`, use [read]. In an `itemBuilder`, return a widget that selects
  /// its own data. An assert catches mistakes in debug mode.
  T select<S, T>(T Function(S state) selector) {
    assert(
      debugDoingBuild,
      'context.select() works only in the build method of the widget that the '
      'context belongs to. In a callback, such as onPressed, use '
      'context.read(). In an itemBuilder or a LayoutBuilder, return a widget '
      'that calls context.select() in its own build method.',
    );
    final selection = _Selection(selector);
    final scope = dependOnInheritedWidgetOfExactType<_InheritedValue<S>>(
      aspect: selection,
    );
    if (scope == null) throw _notFound(S);
    return selection.select(scope.value);
  }
}

FlutterError _notFound(Type type) => FlutterError(
  'No scope above this widget offers the type $type.\n'
  'The context must belong to a widget below the scope. The widget that '
  'creates the scope is not below it. A dialog, another route and a dragged '
  'list row are not either, because Flutter shows them in an overlay.\n'
  'The type must match exactly, so a supertype finds nothing.',
);

class _InheritedViewModel<VM extends Object> extends InheritedWidget {
  const _InheritedViewModel({required this.viewModel, required super.child});

  final VM viewModel;

  // A scope never replaces its view model.
  @override
  bool updateShouldNotify(_InheritedViewModel<VM> oldWidget) => false;
}

class _InheritedValue<S> extends InheritedWidget {
  const _InheritedValue({required this.value, required super.child});

  final S value;

  // Every selection compares its own part, so this need not compare the whole.
  @override
  bool updateShouldNotify(_InheritedValue<S> oldWidget) =>
      !identical(oldWidget.value, value);

  @override
  InheritedElement createElement() => _InheritedValueElement<S>(this);
}

// Rebuilds a widget only when a part that it has selected changes.
class _InheritedValueElement<S> extends InheritedElement {
  _InheritedValueElement(_InheritedValue<S> super.widget);

  @override
  void updateDependencies(Element dependent, Object? aspect) {
    var build = getDependencies(dependent) as _Build<S>?;
    if (build == null || build.isOver) {
      build = _Build();
      setDependencies(dependent, build);
    }
    build.selections.add(aspect! as _Selection<S, Object?>);
  }

  @override
  void notifyDependent(_InheritedValue<S> oldWidget, Element dependent) {
    final selections = (getDependencies(dependent)! as _Build<S>).selections;
    final next = (widget as _InheritedValue<S>).value;
    if (selections.any((selection) => selection.isChangedIn(next))) {
      // The next build selects again, but only what it still needs.
      selections.clear();
      dependent.didChangeDependencies();
    }
  }
}

// What a widget has selected in one build.
class _Build<S> {
  _Build() {
    // A build is synchronous, so it is over when this runs. The next selection
    // belongs to a new build, which starts over.
    scheduleMicrotask(() => isOver = true);
  }

  bool isOver = false;

  final List<_Selection<S, Object?>> selections = [];
}

// One call of [ScopeContext.select].
class _Selection<S, T> {
  _Selection(this._selector);

  final T Function(S state) _selector;

  // Nothing equals the first value. So if the selector throws, any change of
  // the state rebuilds the widget, because it may bring the data back.
  Object? _selected = Object();

  T select(S state) {
    final selected = _selector(state);
    _selected = selected;
    return selected;
  }

  bool isChangedIn(S next) {
    try {
      return _selector(next) != _selected;
    } on Object {
      // The item of a list row may be gone. Then the row is removed before it
      // could rebuild. If the row stays, its build reports the error.
      return true;
    }
  }
}
