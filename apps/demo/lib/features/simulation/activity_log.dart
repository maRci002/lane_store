import 'dart:async';

import 'package:lane_store/lane_store.dart';
import 'package:lane_store_demo/features/simulation/log_entry.dart';

/// Remembers what the lanes of the screens did.
final class ActivityLog {
  ActivityLog() {
    // A lane may report in the middle of a build, when nothing on the screen may
    // change. The stream brings the entry a little later, and not after close().
    unawaited(_log.restart(() => _events.stream.map(_add)));
  }

  static const _maxLength = 50;

  final _events = StreamController<LogEntry>();
  final _entries = Store(const <LogEntry>[]);
  late final _log = Lane(_entries);

  /// The newest first.
  Readable<List<LogEntry>> get entries => _entries;

  /// The [LaneObserver] for the view models of the screens.
  void record(String? lane, String? operation, LaneEvent event) => _events.add(
    LogEntry(
      time: DateTime.now(),
      lane: lane,
      operation: operation,
      event: event,
    ),
  );

  void clear() => _entries.update((_) => const []);

  Future<void> close() => _entries.close();

  // Scrolling can repeat the same event many times, so it only counts them.
  static Update<List<LogEntry>> _add(LogEntry entry) =>
      (entries) => List.unmodifiable(switch (entries) {
        [final last, ...final older] when _isRepeated(last, entry) => [
          LogEntry(
            time: entry.time,
            lane: entry.lane,
            operation: entry.operation,
            event: entry.event,
            count: last.count + 1,
          ),
          ...older,
        ],
        _ => [entry, ...entries.take(_maxLength - 1)],
      });

  static bool _isRepeated(LogEntry last, LogEntry entry) =>
      (last.lane, last.operation, last.event) ==
      (entry.lane, entry.operation, entry.event);
}
