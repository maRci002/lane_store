import 'dart:async';

import 'package:lane_store/lane_store.dart';
import 'package:test/test.dart';

void main() {
  test('an observer hears what happens to every operation', () async {
    final log = <String>[];
    final store = Store(
      0,
      observer: (lane, operation, event) =>
          log.add('$lane/$operation ${event.name}'),
    );
    final prices = Lane(store, debugLabel: 'prices');
    final pages = Lane(store, debugLabel: 'pages');
    final feed = StreamController<Update<int>>();
    final page = StreamController<Update<int>>();

    unawaited(prices.restart(() => feed.stream, debugLabel: 'watch'));
    unawaited(pages.drop(() => page.stream, debugLabel: 'loadMore'));
    unawaited(pages.drop(() => page.stream, debugLabel: 'loadMore'));
    await pages.restart(() async* {}, debugLabel: 'refresh');
    await expectLater(
      pages.restart(() => throw StateError('bug'), debugLabel: 'refresh'),
      throwsStateError,
    );
    unawaited(store.close());

    expect(log, [
      'prices/watch started',
      'pages/loadMore started',
      'pages/loadMore dropped',
      'pages/loadMore replaced',
      'pages/refresh started',
      'pages/refresh completed',
      'pages/refresh started',
      'pages/refresh failed',
      'prices/watch closed',
    ]);
  });

  test('a missing label is null', () async {
    final log = <(String?, String?, LaneEvent)>[];
    final store = Store(
      0,
      observer: (lane, operation, event) => log.add((lane, operation, event)),
    );

    await Lane(store).drop(() async* {});

    expect(log, [
      (null, null, LaneEvent.started),
      (null, null, LaneEvent.completed),
    ]);
  });

  test('a call on a closed store is not reported', () async {
    final log = <LaneEvent>[];
    final store = Store(0, observer: (_, _, event) => log.add(event));
    final lane = Lane(store);
    await store.close();

    for (final start in [lane.restart, lane.drop]) {
      await expectLater(start(() async* {}), throwsStateError);
    }

    expect(log, isEmpty);
  });

  test('a replaced operation that fails later is not reported again', () async {
    final log = <String>[];
    final errors = <Object>[];
    await runZonedGuarded(() async {
      final store = Store(
        0,
        observer: (_, operation, event) => log.add('$operation ${event.name}'),
      );
      final lane = Lane(store);
      final reply = Completer<void>();
      unawaited(
        lane.restart(() async* {
          await reply.future;
        }, debugLabel: 'first'),
      );
      await pumpEventQueue();

      await lane.restart(() {
        unawaited(lane.restart(() async* {}, debugLabel: 'third'));
        throw StateError('bug');
      }, debugLabel: 'second');
      reply.completeError(StateError('bug'));
      await pumpEventQueue();
    }, (error, _) => errors.add(error));

    expect(log, [
      'first started',
      'first replaced',
      'second started',
      'second replaced',
      'third started',
      'third completed',
    ]);
    expect(errors, [isStateError, isStateError]);
  });

  test('an operation that ends before it could run is reported too', () async {
    final log = <String>[];
    final store = Store(
      0,
      observer: (_, operation, event) => log.add('$operation ${event.name}'),
    );
    final lane = Lane(store);
    // Both callbacks are called while the lane is switching to the next one.
    final last = StreamController<Update<int>>(
      onCancel: () => unawaited(store.close()),
    );
    final first = StreamController<Update<int>>(
      onCancel: () =>
          unawaited(lane.restart(() => last.stream, debugLabel: 'third')),
    );

    unawaited(lane.restart(() => first.stream, debugLabel: 'first'));
    await lane.restart(() async* {}, debugLabel: 'second');
    await lane.restart(() async* {}, debugLabel: 'fourth');

    expect(log, [
      'first started',
      'first replaced',
      'second started',
      'second replaced',
      'third started',
      'third replaced',
      'fourth started',
      'fourth closed',
    ]);
  });

  test('a feed that ends during close is reported as closed', () async {
    final log = <String>[];
    final store = Store(
      0,
      observer: (_, operation, event) => log.add('$operation ${event.name}'),
    );
    final prices = StreamController<Update<int>>(sync: true);
    final orders = StreamController<Update<int>>(
      // Both feeds may share a connection.
      onCancel: () => unawaited(prices.close()),
    );
    unawaited(Lane(store).restart(() => orders.stream, debugLabel: 'orders'));
    unawaited(Lane(store).restart(() => prices.stream, debugLabel: 'prices'));

    await store.close();

    expect(log, [
      'orders started',
      'prices started',
      'orders closed',
      'prices closed',
    ]);
  });

  test('an error handler that closes the store keeps the order', () async {
    final log = <String>[];
    late final Store<int> store;
    runZonedGuarded(() {
      store = Store(
        0,
        observer: (_, operation, event) {
          log.add('$operation ${event.name}');
          if (event == LaneEvent.replaced) throw StateError('observer');
        },
      );
      final lane = Lane(store);
      final first = StreamController<Update<int>>();
      final second = StreamController<Update<int>>();
      unawaited(lane.restart(() => first.stream, debugLabel: 'first'));
      unawaited(lane.restart(() => second.stream, debugLabel: 'second'));
    }, (_, _) => unawaited(store.close()));
    await pumpEventQueue();

    expect(log, [
      'first started',
      'first replaced',
      'second started',
      'second closed',
    ]);
  });

  for (final bad in LaneEvent.values) {
    test('an observer that throws on ${bad.name} disturbs nobody', () async {
      final log = <LaneEvent>[];
      final errors = <Object>[];
      final store = Store(
        0,
        observer: (_, _, event) {
          log.add(event);
          if (event == bad) throw StateError('observer');
        },
      );
      final lane = Lane(store);
      final first = StreamController<Update<int>>();
      final last = StreamController<Update<int>>();
      var finished = false;

      // Not awaited: if the error got out, this future would never complete.
      unawaited(
        runZonedGuarded(() async {
          final replaced = lane.restart(() => first.stream);
          await lane.drop(() async* {});
          await lane.restart(() async* {
            yield (n) => n + 1;
          });
          await replaced;
          await expectLater(
            lane.restart(() => throw const FormatException('bug')),
            throwsFormatException,
          );
          final closed = lane.drop(() => last.stream);
          await store.close();
          await closed;
          finished = true;
        }, (error, _) => errors.add(error)),
      );
      await pumpEventQueue();

      expect((finished, store.value), (true, 1));
      expect((first.hasListener, last.hasListener), (false, false));
      expect(log, [
        LaneEvent.started,
        LaneEvent.dropped,
        LaneEvent.replaced,
        LaneEvent.started,
        LaneEvent.completed,
        LaneEvent.started,
        LaneEvent.failed,
        LaneEvent.started,
        LaneEvent.closed,
      ]);
      final thrown = log.where((event) => event == bad).length;
      expect(errors, List.filled(thrown, isStateError));
    });
  }
}
