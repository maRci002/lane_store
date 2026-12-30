import 'package:equatable/equatable.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/domain/trade.dart';
import 'package:lane_store_demo/domain/value_getter.dart';

enum TradesStatus {
  /// The first page is on its way. The old list stays until it arrives.
  loading,

  /// Nothing is on its way.
  loaded,

  /// The first page has failed.
  loadingError,

  /// The next page is on its way.
  paginating,

  /// The next page has failed.
  paginatingError,
}

final class TradesState extends Equatable {
  const TradesState() : this._();

  const TradesState._({
    this.status = TradesStatus.loading,
    this.failure,
    this.trades = const [],
    this.nextCursor,
  }) : assert(
         (failure != null) ==
             (status == TradesStatus.loadingError ||
                 status == TradesStatus.paginatingError),
         'An error status needs a failure, and no other status may have one.',
       );

  final TradesStatus status;

  /// What went wrong, or null unless the status is an error.
  final Failure? failure;

  /// The newest first.
  final List<Trade> trades;

  /// Where the next page starts, or null after the last one.
  final String? nextCursor;

  TradesState copyWith({
    TradesStatus? status,
    ValueGetter<Failure?>? failure,
    List<Trade>? trades,
    ValueGetter<String?>? nextCursor,
  }) => TradesState._(
    status: status ?? this.status,
    failure: failure != null ? failure() : this.failure,
    trades: trades == null ? this.trades : List.unmodifiable(trades),
    nextCursor: nextCursor != null ? nextCursor() : this.nextCursor,
  );

  @override
  List<Object?> get props => [status, failure, trades, nextCursor];
}
