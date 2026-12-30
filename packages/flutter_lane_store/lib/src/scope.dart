import 'dart:async';

import 'package:flutter/widgets.dart';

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
///     child: const Text('Add one'),
///   );
/// }
/// ```
///
/// The scope keeps its view model when it is rebuilt, even with other
/// callbacks. To start over, for example when the screen switches to another
/// account, give the scope another [key].
final class ViewModelScope<VM extends Object> extends StatefulWidget {
  /// Creates a scope for the widgets in [child].
  const ViewModelScope({
    required this.create,
    required this.close,
    required this.child,
    super.key,
  });

  /// Creates the view model. Called once, when the scope enters the tree.
  ///
  /// It must return a new view model, because the scope closes it in the end.
  final VM Function() create;

  /// Closes the view model. Called once, when the scope leaves the tree.
  ///
  /// The scope does not wait for the returned future, so a slow cleanup does
  /// not hold up the screen. An error in it goes to the current [Zone].
  final Future<void> Function(VM vm) close;

  /// The widgets that can use the view model.
  final Widget child;

  @override
  State<ViewModelScope<VM>> createState() => _ViewModelScopeState<VM>();
}

class _ViewModelScopeState<VM extends Object>
    extends State<ViewModelScope<VM>> {
  late final VM _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = widget.create();
  }

  @override
  void dispose() {
    // An error thrown in dispose would keep Flutter from disposing other
    // widgets. Future.sync passes it to the zone instead.
    unawaited(Future.sync(() => widget.close(_viewModel)));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _InheritedViewModel(viewModel: _viewModel, child: widget.child);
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
  VM read<VM extends Object>() {
    final scope = getInheritedWidgetOfExactType<_InheritedViewModel<VM>>();
    if (scope == null) throw _notFound(VM);
    return scope.viewModel;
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
