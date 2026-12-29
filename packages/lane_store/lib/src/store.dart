import 'dart:async';

/// A function that turns the current state into the next one.
///
/// It must be pure: it returns a new state and leaves the current one as it is.
typedef Update<S> = S Function(S current);

/// The read-only side of a [Store].
///
/// A view model keeps its store private and exposes it as a [Readable], so the
/// widgets can read the state, but only the view model can change it.
abstract interface class Readable<T> {
  /// The current state.
  T get value;

  /// Calls [onChange] after every change, until the returned function is called.
  ///
  /// [onChange] gets no value, it reads [value]. So it always sees the latest
  /// state, and it may skip an intermediate one when another listener changes
  /// the state again.
  ///
  /// A listener added while the others are being called has to wait for the next
  /// change. One that is removed in the meantime is not called any more.
  void Function() listen(void Function() onChange);
}

/// Holds a state and tells its listeners about every change.
///
/// ```dart
/// final class CounterViewModel {
///   final _count = Store(0);
///
///   Readable<int> get count => _count;
///
///   void increment() => _count.update((n) => n + 1);
/// }
/// ```
///
/// The state must be immutable. A list changed in place still equals itself, so
/// the listeners would not be told.
final class Store<S> implements Readable<S> {
  /// Creates a store that starts with the given state.
  Store(this._value);

  S _value;

  // Every call of [listen] has its own key, so the same function can listen
  // twice, and each of the two can be removed on its own.
  final Map<Object, void Function()> _listeners = {};

  // True while the function passed to [update] is running.
  bool _isUpdating = false;

  @override
  S get value => _value;

  /// Changes the state to the result of [change], and calls the listeners
  /// before it returns.
  ///
  /// Nothing happens if the result equals the current state. An error in
  /// [change] reaches the caller and leaves the state as it was. An error in a
  /// listener goes to the current [Zone], and the others are still called.
  ///
  /// [change] must not call [update] on the same store, because one of the two
  /// changes would be lost. An assert catches this in debug mode.
  void update(Update<S> change) {
    assert(
      !_isUpdating,
      'update() was called inside the function passed to update() on the same '
      'store, so one of the two changes would be lost. Make both changes in '
      'one function.',
    );
    final S next;
    _isUpdating = true;
    try {
      next = change(_value);
    } finally {
      _isUpdating = false;
    }
    if (next == _value) return;
    _value = next;
    _notify();
  }

  @override
  void Function() listen(void Function() onChange) {
    final key = Object();
    _listeners[key] = onChange;
    return () => _listeners.remove(key);
  }

  void _notify() {
    // A listener may add or remove others, so this loops over a copy.
    for (final key in _listeners.keys.toList()) {
      try {
        // Null if an earlier listener has removed this one.
        _listeners[key]?.call();
      } on Object catch (error, stack) {
        Zone.current.handleUncaughtError(error, stack);
      }
    }
  }
}

/// Asynchronous work on a [Lane]: a function that returns a stream of changes.
///
/// Usually it is an `async*` function. A live feed is mapped to changes with
/// [Stream.map]. An `await for` would hold its subscription until the next
/// event, even if the operation was replaced.
typedef Operation<S> = Stream<Update<S>> Function();

/// Lets only one operation at a time change the state of a [Store].
///
/// Operations that write the same data share a lane. The lane defines which
/// operations compete, and the call decides what happens when the lane is busy:
/// [restart] replaces the running operation, [drop] skips the new one.
///
/// ```dart
/// final _trades = Store(const <Trade>[]);
/// late final _pages = Lane(_trades);
///
/// // Replaces a running page load: that page belongs to the old list.
/// Future<void> refresh() => _pages.restart(() async* {
///   final page = await _repository.fetchPage();
///   yield (_) => page;
/// });
///
/// // Skipped while the lane is busy.
/// Future<void> loadMore() => _pages.drop(() async* {
///   final page = await _repository.fetchPage(after: _trades.value.lastOrNull);
///   yield (trades) => [...trades, ...page];
/// });
/// ```
///
/// Every change is applied to the current state, so a change made while the
/// operation was waiting is kept. The first one comes shortly after the call,
/// because an `async*` body starts asynchronously. An immediate change uses
/// [Store.update].
///
/// The returned future tells when to stop waiting, not what happened. A skipped
/// or replaced call completes normally, and the outcome is in the state. That
/// includes expected failures, such as being offline. Any other error is a bug:
/// it ends the operation and completes the future.
///
/// An error in the `onCancel` callback of a feed always goes to the current
/// [Zone]. So does an error in the rest of an `async*` body after the operation
/// was replaced. An error that the stream has not delivered by then is lost.
final class Lane<S> {
  /// Creates a lane that changes the state of the given store.
  ///
  /// Keep it in a field, because two lanes do not know about each other.
  Lane(this._store);

  final Store<S> _store;

  // The operation that was started last. The lane is busy while it is active.
  _Run<S>? _latest;

  /// Starts [operation], and replaces the running one.
  ///
  /// The replaced operation cannot change the state any more, and its caller
  /// stops waiting at once. An `async*` function still runs to its next `yield`,
  /// and the new operation does not wait for that.
  Future<void> restart(Operation<S> operation) {
    final replaced = _latest;
    final done = Completer<void>();
    final run = _latest = _Run(_store, done);
    // Cancelling the old operation may run code that uses this lane, such as an
    // `onCancel` callback. So the new one takes the lane first, and starts only
    // if it still has it.
    replaced?.end();
    if (run.isActive) run.start(operation);
    return done.future;
  }

  /// Starts [operation], or skips it if another one is running.
  ///
  /// The lane is busy as soon as this is called, so a double tap cannot start
  /// two loads.
  Future<void> drop(Operation<S> operation) {
    if (_latest?.isActive ?? false) return Future.value();
    return restart(operation);
  }
}

// One operation that was started on a lane.
final class _Run<S> {
  _Run(this._store, this._done);

  final Store<S> _store;

  // Both are null after the end. The lane keeps its last run, which must not
  // keep an error or a stream alive.
  Completer<void>? _done;
  StreamSubscription<Update<S>>? _subscription;

  // Only an active run may change the state.
  bool get isActive => _done != null;

  void start(Operation<S> operation) {
    try {
      final changes = operation();
      // The operation may have restarted its own lane.
      if (!isActive) return;
      // Not with cancelOnError: it holds an error back until the cleanup is
      // done, and loses it if the operation is replaced in the meantime.
      _subscription = changes.listen(_apply, onError: _fail, onDone: end);
    } on Object catch (error, stack) {
      _fail(error, stack);
    }
    // An `onListen` callback may have restarted the lane too, before there was a
    // subscription to cancel.
    if (!isActive) _cancel();
  }

  void end() {
    final done = _done;
    if (done == null) return;
    _done = null;
    done.complete();
    _cancel();
  }

  void _apply(Update<S> change) {
    // A cancelled stream should send nothing more, but the state must not
    // depend on that.
    if (!isActive) return;
    try {
      _store.update(change);
    } on Object catch (error, stack) {
      _fail(error, stack);
    }
  }

  void _fail(Object error, StackTrace stack) {
    final done = _done;
    if (done == null) {
      // Its caller has already stopped waiting.
      Zone.current.handleUncaughtError(error, stack);
      return;
    }
    _done = null;
    done.completeError(error, stack);
    _cancel();
  }

  void _cancel() {
    final subscription = _subscription;
    _subscription = null;
    // Nobody waits for the returned future, so a late error goes to the zone.
    unawaited(subscription?.cancel());
  }
}
