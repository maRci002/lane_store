import 'dart:async';

import 'package:lane_store/lane_store.dart';
import 'package:test/test.dart';

void main() {
  test('update changes the state and calls the listeners before returning', () {
    final store = Store(0);
    final seen = <int>[];
    store.listen(() => seen.add(store.value));

    store.update((n) => n + 1);

    expect(store.value, 1);
    expect(seen, [1]);
  });

  test('a state equal to the current one is not announced', () {
    final store = Store(const Duration(seconds: 1));
    var calls = 0;
    store.listen(() => calls++);

    // Equal, but not the same object.
    store.update((d) => Duration(seconds: d.inSeconds));

    expect(calls, 0);
  });

  test('the same function can listen twice and be removed one by one', () {
    final store = Store(0);
    var calls = 0;
    void onChange() => calls++;
    final stopFirst = store.listen(onChange);
    final stopSecond = store.listen(onChange);

    store.update((n) => n + 1);
    expect(calls, 2);

    calls = 0;
    stopFirst();
    stopFirst(); // Does nothing the second time.
    store.update((n) => n + 1);
    expect(calls, 1);

    calls = 0;
    stopSecond();
    store.update((n) => n + 1);
    expect(calls, 0);
  });

  test('a listener removed during a notification is skipped', () {
    final store = Store(0);
    late final void Function() stop;
    var called = false;
    store.listen(() => stop());
    stop = store.listen(() => called = true);

    store.update((n) => n + 1);

    expect(called, isFalse);
  });

  test('a listener added during a notification waits for the next change', () {
    final store = Store(0);
    final seen = <int>[];
    var added = false;
    store.listen(() {
      if (added) return;
      added = true;
      store.listen(() => seen.add(store.value));
    });

    store.update((n) => n + 1);
    expect(seen, isEmpty);

    store.update((n) => n + 1);
    expect(seen, [2]);
  });

  test('if a listener changes the state again, the others see the latest', () {
    final store = Store(0);
    final seen = <int>{};
    store.listen(() {
      if (store.value == 1) store.update((_) => 2);
    });
    store.listen(() => seen.add(store.value));

    store.update((_) => 1);

    expect(store.value, 2);
    expect(seen, {2});
  });

  test('an error in a listener goes to the zone and disturbs nobody else', () {
    final store = Store(0);
    final log = <String>[];
    final errors = <Object>[];
    store.listen(() => throw StateError('bug'));
    store.listen(() => log.add('second listener'));

    runZonedGuarded(() {
      store.update((n) => n + 1);
      log.add('update returned');
    }, (error, _) => errors.add(error));

    expect(log, ['second listener', 'update returned']);
    expect(errors, [isStateError]);
  });

  test('an error in the update function reaches the caller', () {
    final store = Store(0);
    var calls = 0;
    store.listen(() => calls++);

    expect(
      () => store.update((_) => throw StateError('bug')),
      throwsStateError,
    );
    expect((store.value, calls), (0, 0));

    // The store still works.
    store.update((n) => n + 1);
    expect((store.value, calls), (1, 1));
  });

  test('an update inside an update function fails an assert', () {
    final store = Store(0);

    expect(
      () => store.update((n) {
        store.update((_) => 10);
        return n + 1;
      }),
      throwsA(isA<AssertionError>()),
    );
  });
}
