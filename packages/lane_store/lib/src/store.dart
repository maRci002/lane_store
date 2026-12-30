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

  /// Calls [onChange] after every change, until the returned function is called
  /// or the store is closed.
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
///
///   Future<void> close() => _count.close();
/// }
/// ```
///
/// The state must be immutable. A list changed in place still equals itself, so
/// the listeners would not be told.
final class Store<S> implements Readable<S> {
  /// Creates a store that starts with the given state.
  ///
  /// The observer hears what happens to the operations on the lanes of this
  /// store.
  Store(this._value, {this._observer});

  S _value;

  final LaneObserver? _observer;

  // Every call of [listen] has its own key, so the same function can listen
  // twice, and each of the two can be removed on its own.
  final Map<Object, void Function()> _listeners = {};

  // True while the function passed to [update] is running.
  bool _isUpdating = false;

  // The operations that are running now, on any lane.
  final Set<_Run<S>> _runs = {};

  // One future for every cancelled operation that is still cleaning up. Some of
  // them may have been replaced long before the store is closed.
  final Set<Future<void>> _cleanups = {};

  bool _isClosed = false;

  // What [close] returns. An `onListen` or `onCancel` callback may close the
  // store too, and the cleanup of its stream is not known until the callback
  // returns. So the cleanups are read a microtask later.
  late final Future<void> _cleanedUp = Future.microtask(
    () => Future.wait(_cleanups),
  );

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
  ///
  /// Throws a [StateError] if the store is closed.
  void update(Update<S> change) {
    _checkOpen();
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
    _checkOpen(); // Again, because [change] may have closed the store.
    if (next == _value) return;
    _value = next;
    _notify();
  }

  @override
  void Function() listen(void Function() onChange) {
    final key = Object();
    // A closed store never changes again, so it does not hold on to a listener.
    if (!_isClosed) _listeners[key] = onChange;
    return () => _listeners.remove(key);
  }

  /// Ends everything that belongs to this store.
  ///
  /// At once, the state is frozen, the listeners are removed, and the running
  /// operations are cancelled, so their callers stop waiting. The last state
  /// can still be read.
  ///
  /// The returned future completes when all cancelled operations have finished
  /// their cleanup, such as a `finally` block, including the ones that were
  /// replaced earlier. An error in the cleanup goes to the current [Zone], not
  /// to this future. Calling this again returns the same future.
  ///
  /// If an operation waits for a reply that never comes, the future never
  /// completes. An operation must not wait for this future, not even in its
  /// cleanup, because it would wait for itself.
  ///
  /// Dart does not always report the end of a cleanup correctly. The future
  /// completes too early if a feed ends by itself and closes the store in its
  /// `onCancel` callback. It never completes if the cleanup of a feed waits for
  /// a future that fails in another error zone. A stream inside `yield*` that
  /// closes the store in its `onListen` callback stays connected, and the
  /// future completes only after that stream has ended.
  ///
  /// Changing a closed store or starting work on it is a bug: [update] throws a
  /// [StateError], and [Lane.restart] and [Lane.drop] deliver one through their
  /// future.
  Future<void> close() {
    _isClosed = true;
    _listeners.clear();
    // Cancelling one stream may end another or make it fail, for example if they
    // share a connection. So all operations end before the first cancellation.
    final runs = _runs.toList();
    for (final run in runs) {
      run.end(LaneEvent.closed);
    }
    for (final run in runs) {
      run.cancel();
    }
    return _cleanedUp;
  }

  void _checkOpen() {
    if (_isClosed) throw StateError('Cannot update a closed store.');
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
/// The returned future tells when to stop waiting, not what happened. A call
/// that was skipped, replaced or ended by [Store.close] completes normally, and
/// the outcome is in the state. That includes expected failures, such as being
/// offline. Any other error is a bug: it ends the operation and completes the
/// future. Starting an operation on a closed store is a bug too: it does not
/// run, and the future completes with a [StateError].
///
/// An error in the `onCancel` callback of a feed always goes to the current
/// [Zone]. So does an error in the rest of an `async*` body after the operation
/// was replaced or its store was closed. An error that the stream has not
/// delivered by then is lost.
///
/// To log what happens to the operations, give the store a [LaneObserver].
final class Lane<S> {
  /// Creates a lane that changes the state of the given store.
  ///
  /// Keep it in a field, because two lanes do not know about each other. The
  /// debug label names the lane for a [LaneObserver], and has no other effect.
  Lane(this._store, {this._debugLabel});

  final Store<S> _store;

  final String? _debugLabel;

  // The operation that was started last. The lane is busy while it is active.
  _Run<S>? _latest;

  /// Starts [operation], and replaces the running one.
  ///
  /// The replaced operation cannot change the state any more, and its caller
  /// stops waiting at once. An `async*` function still runs to its next `yield`,
  /// and the new operation does not wait for that.
  ///
  /// The [debugLabel] names the operation for a [LaneObserver].
  Future<void> restart(Operation<S> operation, {String? debugLabel}) {
    if (_store._isClosed) {
      return Future.error(
        StateError('Cannot start an operation on a closed store.'),
        StackTrace.current,
      );
    }
    final replaced = _latest;
    final done = Completer<void>();
    final run = _latest = _Run(this, debugLabel, done);
    // Cancelling the old operation may run code that uses this lane or closes
    // the store, such as an `onCancel` callback. So the new one takes the lane
    // first, and runs only if it still has it. Such code may also end the new
    // one at once, so its start is reported before the cancellation.
    replaced?.end(LaneEvent.replaced);
    run.report(LaneEvent.started);
    replaced?.cancel();
    if (run.isActive) run.start(operation);
    return done.future;
  }

  /// Starts [operation], or skips it if another one is running.
  ///
  /// The lane is busy as soon as this is called, so a double tap cannot start
  /// two loads.
  ///
  /// The [debugLabel] names the operation for a [LaneObserver].
  Future<void> drop(Operation<S> operation, {String? debugLabel}) {
    if (_latest?.isActive ?? false) {
      _report(debugLabel, LaneEvent.dropped);
      return Future.value();
    }
    return restart(operation, debugLabel: debugLabel);
  }

  void _report(String? operation, LaneEvent event) {
    try {
      _store._observer?.call(_debugLabel, operation, event);
    } on Object catch (error, stack) {
      // Later, because the error handler of the zone may close the store, and
      // the lane may be just switching to the next operation.
      scheduleMicrotask(() => Error.throwWithStackTrace(error, stack));
    }
  }
}

/// What happened to an operation on a [Lane].
///
/// Every call of [Lane.restart] or [Lane.drop] on an open store reports either
/// [started] or [dropped]. An operation that started reports exactly one of the
/// other four when it ends.
enum LaneEvent {
  /// The operation took the lane.
  started,

  /// The operation was skipped, because the lane was busy.
  dropped,

  /// A newer operation took the lane.
  replaced,

  /// The store was closed while the operation was running.
  closed,

  /// The stream of the operation ended.
  ///
  /// This includes an expected failure, because the operation turns it into
  /// state.
  completed,

  /// An error ended the operation, and completed the future of its caller.
  failed,
}

/// Hears what happens to the operations of a [Store], for example to log it.
///
/// ```dart
/// final _trades = Store(
///   const <Trade>[],
///   observer: (lane, operation, event) =>
///       print('$lane/$operation: ${event.name}'),
/// );
/// late final _pages = Lane(_trades, debugLabel: 'pages');
///
/// // Prints "pages/refresh: started", and later "pages/refresh: completed".
/// Future<void> refresh() => _pages.restart(_fetch, debugLabel: 'refresh');
/// ```
///
/// The first two arguments are the debug labels of the lane and the operation,
/// or null if they have none.
///
/// It is called at once, so [Lane.restart], [Lane.drop] and [Store.close] call
/// it before they return. It only watches, and must not start an operation or
/// close the store. An error in it goes to the current [Zone], and does not
/// disturb the lane.
typedef LaneObserver = void Function(
  String? lane,
  String? operation,
  LaneEvent event,
);

// One operation that was started on a lane.
final class _Run<S> {
  _Run(this._lane, this._debugLabel, this._done) {
    _store._runs.add(this);
  }

  final Lane<S> _lane;
  final String? _debugLabel;

  // Both are null after the end. The lane keeps its last run, which must not
  // keep an error or a stream alive.
  Completer<void>? _done;
  StreamSubscription<Update<S>>? _subscription;

  Store<S> get _store => _lane._store;

  // Only an active run may change the state. A closed store has none, not even
  // while [Store.close] is still ending them one by one.
  bool get isActive => _done != null && !_store._isClosed;

  void report(LaneEvent event) => _lane._report(_debugLabel, event);

  void start(Operation<S> operation) {
    try {
      final changes = operation();
      // The operation may have restarted its own lane or closed the store.
      if (!isActive) return;
      // Not with cancelOnError: it holds an error back until the cleanup is
      // done, and loses it if the operation is replaced in the meantime.
      _subscription = changes.listen(_apply, onError: _fail, onDone: _finish);
    } on Object catch (error, stack) {
      _fail(error, stack);
    }
    // An `onListen` callback may have done the same, before there was a
    // subscription to cancel.
    if (!isActive) cancel();
  }

  // Ends the right to change the state, and the caller stops waiting. The
  // stream keeps running until [cancel] is called.
  void end(LaneEvent event) {
    final done = _done;
    if (done == null) return;
    _done = null;
    _store._runs.remove(this);
    done.complete();
    report(event);
  }

  void _finish() {
    // A stream cleans up before it reports that it is done. Cancelling it again
    // would only report an error in that cleanup twice.
    _subscription = null;
    end(LaneEvent.completed);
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
    _store._runs.remove(this);
    done.completeError(error, stack);
    report(LaneEvent.failed);
    cancel();
  }

  void cancel() {
    final subscription = _subscription;
    if (subscription == null) return;
    _subscription = null;
    // [Store.close] waits for the cleanup, but a late error goes to the zone.
    final cleanup = subscription.cancel().then<void>(
      (_) {},
      onError: Zone.current.handleUncaughtError,
    );
    _store._cleanups.add(cleanup);
    unawaited(cleanup.whenComplete(() => _store._cleanups.remove(cleanup)));
  }
}
