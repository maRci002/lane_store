import 'dart:async';

import 'package:lane_store/lane_store.dart';
import 'package:test/test.dart';

void main() {
  test(
    'every change is applied, and the future completes at the end',
    () async {
      final store = Store('empty');
      final seen = <String>[];
      store.listen(() => seen.add(store.value));
      final reply = Completer<String>();

      final load = Lane(store).restart(() async* {
        yield (_) => 'loading';
        final data = await reply.future;
        yield (_) => data;
      });
      expect(seen, isEmpty); // The first change comes after the call.
      await pumpEventQueue();
      expect(seen, ['loading']);

      reply.complete('loaded');
      await load;
      expect(seen, ['loading', 'loaded']);
    },
  );

  test('a change made while an operation is waiting is kept', () async {
    final store = Store((trades: 0, sort: 'newest'));
    final reply = Completer<int>();
    final load = Lane(store).drop(() async* {
      final trades = await reply.future;
      yield (s) => (trades: trades, sort: s.sort);
    });
    await pumpEventQueue();

    store.update((s) => (trades: s.trades, sort: 'price'));
    reply.complete(20);
    await load;

    expect(store.value, (trades: 20, sort: 'price'));
  });

  test('drop skips the new operation while the lane is busy', () async {
    final store = Store(0);
    final lane = Lane(store);
    final reply = Completer<void>();
    var requests = 0;
    Future<void> loadMore() => lane.drop(() async* {
      requests++;
      await reply.future;
      yield (n) => n + 1;
    });

    final first = loadMore();
    await loadMore(); // Skipped, so it does not wait for the reply.
    await pumpEventQueue();
    expect(requests, 1);

    reply.complete();
    await first;
    await loadMore(); // The lane is free again.
    expect((requests, store.value), (2, 2));
  });

  test('the late reply of a replaced operation changes nothing', () async {
    final store = Store(['old']);
    final lane = Lane(store);
    final page = Completer<String>();
    final loadMore = lane.drop(() async* {
      final trade = await page.future;
      yield (trades) => [...trades, trade];
    });
    await pumpEventQueue();

    await lane.restart(() async* {
      yield (_) => ['new'];
    });
    await loadMore; // Completes, although the page has not arrived yet.
    page.complete('late');
    await pumpEventQueue();

    expect(store.value, ['new']);
  });

  test('a replaced operation ends at its next yield', () async {
    final lane = Lane(Store(0));
    final saved = Completer<void>();
    final log = <String>[];
    unawaited(
      lane.restart(() async* {
        try {
          await saved.future;
          log.add('saved');
          yield (n) => n + 1;
          log.add('reload requested');
        } finally {
          log.add('cleaned up');
        }
      }),
    );
    await pumpEventQueue();

    // The new operation does not wait for the old one.
    await lane.restart(() async* {
      log.add('replaced');
    });
    saved.complete();
    await pumpEventQueue();

    expect(log, ['replaced', 'saved', 'cleaned up']);
  });

  test('a replaced feed is cancelled at once', () async {
    final store = Store(0);
    final lane = Lane(store);
    Future<void> watch(StreamController<int> feed) => lane.restart(
      () => feed.stream.map(
        (price) =>
            (_) => price,
      ),
    );
    final first = StreamController<int>();
    final second = StreamController<int>();

    unawaited(watch(first));
    unawaited(watch(second));
    expect((first.hasListener, second.hasListener), (false, true));

    second.add(5);
    await pumpEventQueue();
    expect(store.value, 5);
  });

  test('two lanes of the same store do not affect each other', () async {
    final store = Store(0);
    final reply = Completer<void>();
    final slow = Lane(store).restart(() async* {
      await reply.future;
      yield (n) => n + 1;
    });

    await Lane(store).restart(() async* {
      yield (n) => n + 10;
    });
    expect(store.value, 10);

    reply.complete();
    await slow;
    expect(store.value, 11);
  });

  final alreadyUsed = StreamController<Update<int>>()..stream.listen(null);
  final bugs = <String, Operation<int>>{
    'in the body': () async* {
      throw StateError('bug');
    },
    'in a change': () async* {
      yield (_) => throw StateError('bug');
      yield (_) => 10; // Never applied, the operation has ended.
    },
    'before the stream is returned': () => throw StateError('bug'),
    'when the stream is listened to': () => alreadyUsed.stream,
  };
  for (final MapEntry(key: place, value: operation) in bugs.entries) {
    test('an error $place reaches the caller and frees the lane', () async {
      final store = Store(0);
      final lane = Lane(store);

      await expectLater(lane.restart(operation), throwsStateError);
      await lane.drop(() async* {
        yield (n) => n + 1;
      });
      await pumpEventQueue();

      expect(store.value, 1);
    });
  }

  test('an error of a replaced operation goes to the zone', () async {
    final errors = <Object>[];
    await runZonedGuarded(() async {
      final lane = Lane(Store(0));
      final reply = Completer<int>();
      final replaced = lane.restart(() async* {
        final n = await reply.future;
        yield (_) => n;
      });
      await pumpEventQueue();

      await lane.restart(() async* {});
      reply.completeError(StateError('bug'));
      await replaced; // Completes normally.
      await pumpEventQueue();
    }, (error, _) => errors.add(error));

    expect(errors, [isStateError]);
  });

  test('a feed that ends reports an error in its cleanup only once', () async {
    final errors = <Object>[];
    await runZonedGuarded(() async {
      final feed = StreamController<Update<int>>(
        onCancel: () async => throw StateError('bug'),
      );
      final watch = Lane(Store(0)).restart(() => feed.stream);
      unawaited(feed.close());
      await watch; // Completes normally.
      await pumpEventQueue();
    }, (error, _) => errors.add(error));

    expect(errors, [isStateError]);
  });

  test('an error is not lost if the lane restarts during cleanup', () async {
    final cleanup = Completer<void>();
    final feed = StreamController<Update<int>>(onCancel: () => cleanup.future);
    final lane = Lane(Store(0));
    final watch = lane.restart(() => feed.stream);
    final failed = expectLater(watch, throwsStateError);

    feed.addError(StateError('bug'));
    await pumpEventQueue();
    expect(feed.hasListener, isFalse);
    await lane.restart(() async* {});

    await failed;
  });

  test('an operation that replaces itself still reports its error', () async {
    final errors = <Object>[];
    await runZonedGuarded(() async {
      final lane = Lane(Store(0));
      await lane.restart(() {
        unawaited(lane.restart(() async* {}));
        throw StateError('bug');
      });
    }, (error, _) => errors.add(error));

    expect(errors, [isStateError]);
  });

  test('an operation replaced before its start is not even created', () async {
    final lane = Lane(Store(0));
    final feed = StreamController<Update<int>>(
      // Called while the lane is switching to the next operation.
      onCancel: () => unawaited(lane.restart(() async* {})),
    );
    unawaited(lane.restart(() => feed.stream));

    var created = 0;
    await lane.restart(() {
      created++;
      return const Stream.empty();
    });

    expect(created, 0);
  });

  test('an operation that replaces itself is not listened to', () async {
    final lane = Lane(Store(0));
    var listened = false;
    final feed = StreamController<Update<int>>(onListen: () => listened = true);

    await lane.restart(() {
      unawaited(lane.restart(() async* {}));
      return feed.stream;
    });

    expect(listened, isFalse);
  });

  test('a feed that is replaced in its onListen is cancelled', () async {
    final lane = Lane(Store(0));
    final feed = StreamController<Update<int>>(
      onListen: () => unawaited(lane.restart(() async* {})),
    );

    await lane.restart(() => feed.stream);

    expect(feed.hasListener, isFalse);
  });

  test('a replaced feed that breaks the rules changes nothing', () async {
    final store = Store(0);
    final lane = Lane(store);
    final feed = StreamController<Update<int>>.broadcast(sync: true);
    // A stream must not send events before listen returns, but this one does.
    feed.onListen = () => feed
      ..add((_) => 1)
      ..add((_) => 2);
    store.listen(() {
      if (store.value == 1) unawaited(lane.restart(() async* {}));
    });

    await lane.restart(() => feed.stream);

    expect(store.value, 1);
  });

  test('the lane stays busy while a replaced feed is cancelled', () async {
    final store = Store(0);
    final lane = Lane(store);
    final feed = StreamController<Update<int>>(
      onCancel: () {
        // Skipped, because the lane already belongs to the new operation.
        unawaited(
          lane.drop(() async* {
            yield (n) => n + 10;
          }),
        );
      },
    );
    unawaited(lane.restart(() => feed.stream));

    await lane.restart(() async* {
      yield (n) => n + 1;
    });
    await pumpEventQueue();

    expect(store.value, 1);
  });
}
