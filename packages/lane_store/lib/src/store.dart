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
