import 'dart:async';

import 'package:lane_store/lane_store.dart';
import 'package:test/test.dart';

void main() {
  test('a closed store keeps its last state and refuses an update', () {
    final store = Store(1);
    var called = false;

    unawaited(store.close());

    expect(
      () => store.update((n) {
        called = true;
        return n + 1;
      }),
      throwsStateError,
    );
    expect((store.value, called), (1, false));
  });

  test('a listener that closes the store is the last one called', () {
    final store = Store(0);
    var called = false;
    store.listen(() => unawaited(store.close()));
    store.listen(() => called = true);

    store.update((n) => n + 1);

    expect((store.value, called), (1, false));
  });

  test('an update function that closes the store changes nothing', () {
    final store = Store(0);

    expect(
      () => store.update((n) {
        unawaited(store.close());
        return n + 1;
      }),
      throwsStateError,
    );
    expect(store.value, 0);
  });

  test('an operation on a closed store fails through its future', () async {
    final store = Store(0);
    await store.close();
    // A `late final` lane may be created only now, so this must not throw.
    final lane = Lane(store);
    var created = false;

    for (final start in [lane.restart, lane.drop]) {
      final started = start(() {
        created = true;
        return const Stream.empty();
      });
      await expectLater(started, throwsStateError);
    }
    expect(created, isFalse);
  });

  test('close cancels a feed at once, and its caller stops waiting', () async {
    final store = Store(0);
    final feed = StreamController<int>();
    final watch = Lane(store).restart(
      () => feed.stream.map(
        (price) =>
            (_) => price,
      ),
    );
    expect(feed.hasListener, isTrue);

    unawaited(store.close());

    expect(feed.hasListener, isFalse);
    await watch;
  });

  test('close waits for every finally block, but the callers do not', () async {
    // The user refreshes while a page is loading, then leaves before any reply.
    final store = Store(['old']);
    final lane = Lane(store);
    final log = <String>[];
    Operation<List<String>> load(String name, Future<String> reply) =>
        () async* {
          try {
            final trade = await reply;
            yield (_) => [trade];
            log.add('$name went on');
          } finally {
            log.add('$name cleaned up');
          }
        };
    final page = Completer<String>();
    final list = Completer<String>();
    final loadMore = lane.drop(load('loadMore', page.future));
    await pumpEventQueue();
    final refresh = lane.restart(load('refresh', list.future));
    await pumpEventQueue();

    final closing = store.close().then((_) => log.add('closed'));
    await loadMore;
    await refresh;
    expect(log, isEmpty);

    list.complete('new');
    await pumpEventQueue();
    expect(log, ['refresh cleaned up']); // Still waits for the replaced one.

    page.complete('late');
    await closing;
    expect(log, ['refresh cleaned up', 'loadMore cleaned up', 'closed']);
    expect(store.value, ['old']);
  });

  test('a repeated close waits for the same cleanup', () async {
    final store = Store(0);
    late final Future<void> nested;
    var cleanedUp = false;
    final feed = StreamController<Update<int>>(
      onCancel: () async {
        nested = store.close();
        await pumpEventQueue();
        cleanedUp = true;
      },
    );
    unawaited(Lane(store).restart(() => feed.stream));

    final closing = store.close();
    expect(nested, same(closing));
    expect(store.close(), same(closing));

    await closing;
    expect(cleanedUp, isTrue);
  });

  test('close in an onListen cancels the feed and waits for it', () async {
    final store = Store(0);
    late final Future<void> closing;
    var cleanedUp = false;
    final feed = StreamController<Update<int>>(
      onListen: () => closing = store.close(),
      onCancel: () async {
        await pumpEventQueue();
        cleanedUp = true;
      },
    );

    await Lane(store).restart(() => feed.stream);
    expect((feed.hasListener, cleanedUp), (false, false));

    await closing;
    expect(cleanedUp, isTrue);
  });

  test('close while an operation is being replaced ends both', () async {
    final store = Store(0);
    final lane = Lane(store);
    late final Future<void> closing;
    var cleanedUp = false;
    final feed = StreamController<Update<int>>(
      onCancel: () async {
        closing = store.close();
        await pumpEventQueue();
        cleanedUp = true;
      },
    );
    unawaited(lane.restart(() => feed.stream));

    var created = false;
    await lane.restart(() {
      created = true;
      return const Stream.empty();
    });
    expect((created, cleanedUp), (false, false));

    await closing;
    expect(cleanedUp, isTrue);
  });

  test('an event that arrives during close is ignored', () async {
    final store = Store(0);
    final prices = StreamController<Update<int>>(sync: true);
    final orders = StreamController<Update<int>>(
      // Both feeds may share a connection that sends a last event.
      onCancel: () => prices.add((_) => 1),
    );
    unawaited(Lane(store).restart(() => orders.stream));
    final watch = Lane(store).restart(() => prices.stream);

    await store.close();

    await watch; // Completes normally, although the store refuses updates.
    expect(store.value, 0);
  });

  test('an error that arrives during close goes to the zone', () async {
    final errors = <Object>[];
    var stopped = false;
    runZonedGuarded(() {
      final store = Store(0);
      final prices = StreamController<Update<int>>(sync: true);
      final orders = StreamController<Update<int>>(
        // Both feeds may share a connection that reports a last error.
        onCancel: () => prices.addError(StateError('bug')),
      );
      unawaited(Lane(store).restart(() => orders.stream));
      final watch = Lane(store).restart(() => prices.stream);
      unawaited(watch.then((_) => stopped = true));

      unawaited(store.close());
    }, (error, _) => errors.add(error));
    await pumpEventQueue();

    expect(stopped, isTrue); // The caller does not get the error.
    expect(errors, [isStateError]);
  });

  test('an error in the cleanup goes to the zone, not to close', () async {
    final errors = <Object>[];
    await runZonedGuarded(() async {
      final store = Store(0);
      final feed = StreamController<Update<int>>(
        onCancel: () => throw StateError('bug'),
      );
      final reply = Completer<void>();
      unawaited(Lane(store).restart(() => feed.stream));
      unawaited(
        Lane(store).restart(() async* {
          await reply.future;
        }),
      );
      await pumpEventQueue();

      final closing = store.close();
      reply.completeError(const FormatException('bug'));
      await closing; // Completes normally.
    }, (error, _) => errors.add(error));

    expect(errors, [isStateError, isFormatException]);
  });

  test('close waits for an operation replaced in another zone', () async {
    // Dart reports an error in the zone it comes from, and a listener in another
    // zone never hears of it. So close must not wait for the failing future.
    final store = Store(0);
    final reply = Completer<void>();
    final errors = <Object>[];
    await runZonedGuarded(() async {
      final lane = Lane(store);
      unawaited(
        lane.restart(() async* {
          await reply.future;
          throw StateError('bug');
        }),
      );
      await pumpEventQueue();
      await lane.restart(() async* {});
    }, (error, _) => errors.add(error));

    final closing = store.close();
    reply.complete();
    await closing;

    expect(errors, [isStateError]);
  });
}
