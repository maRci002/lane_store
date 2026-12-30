import 'package:equatable/equatable.dart';
import 'package:lane_store/lane_store.dart';

/// Something that happened to an operation on a lane.
final class LogEntry extends Equatable {
  const LogEntry({
    required this.time,
    required this.lane,
    required this.operation,
    required this.event,
    this.count = 1,
  });

  /// When it happened the last time.
  final DateTime time;

  final String? lane;
  final String? operation;
  final LaneEvent event;

  /// How many times it happened in a row.
  final int count;

  @override
  List<Object?> get props => [time, lane, operation, event, count];
}
