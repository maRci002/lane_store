import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store/lane_store.dart';
import 'package:lane_store_demo/features/simulation/activity_log.dart';
import 'package:lane_store_demo/features/simulation/log_entry.dart';

void main() {
  late ActivityLog log;

  setUp(() => log = ActivityLog());

  List<String> entries() => [
    for (final LogEntry(:lane, :operation, :event, :count) in log.entries.value)
      '$lane/$operation ${event.name} $count',
  ];

  test(
    'the newest entry is the first, and repeated ones are counted',
    () async {
      log
        ..record('pages', 'loadMore', LaneEvent.started)
        ..record('pages', 'loadMore', LaneEvent.dropped)
        ..record('pages', 'loadMore', LaneEvent.dropped)
        ..record('pages', 'loadMore', LaneEvent.completed);
      await pumpEventQueue();

      expect(entries(), [
        'pages/loadMore completed 1',
        'pages/loadMore dropped 2',
        'pages/loadMore started 1',
      ]);
    },
  );

  test('an entry comes later, because a build may be running now', () async {
    var changes = 0;
    log.entries.listen(() => changes++);

    log.record('pages', 'refresh', LaneEvent.started);
    expect(changes, 0);

    await pumpEventQueue();
    expect(changes, 1);
  });

  test('only the last 50 entries are kept', () async {
    for (var i = 0; i < 60; i++) {
      log.record('pages', '$i', LaneEvent.started);
    }
    await pumpEventQueue();

    expect(log.entries.value, hasLength(50));
    expect(log.entries.value.first.operation, '59');
  });

  test('a cleared log goes on', () async {
    log.record('pages', 'refresh', LaneEvent.started);
    await pumpEventQueue();
    log.clear();
    expect(entries(), isEmpty);

    log.record('pages', 'refresh', LaneEvent.completed);
    await pumpEventQueue();
    expect(entries(), ['pages/refresh completed 1']);
  });

  test('what comes around closing is ignored', () async {
    log.record('pages', 'refresh', LaneEvent.started);
    unawaited(log.close());
    log.record('pages', 'refresh', LaneEvent.closed);
    await pumpEventQueue();

    expect(entries(), isEmpty);
  });
}
