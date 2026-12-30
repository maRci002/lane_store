import 'package:lane_store/lane_store.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/domain/trade_repository.dart';
import 'package:lane_store_demo/features/trades/trades_state.dart';

final class TradesViewModel {
  TradesViewModel(this._repository, {LaneObserver? observer})
    : _state = Store(const TradesState(), observer: observer);

  final TradeRepository _repository;
  final Store<TradesState> _state;

  // Shared by everything that writes the list.
  late final _pages = Lane(_state, debugLabel: 'pages');

  Readable<TradesState> get state => _state;

  /// Loads the newest trades, and replaces the list with them.
  ///
  /// It also replaces a running request, because a page of the old list does
  /// not belong to the new one.
  Future<void> refresh() => _pages.restart(() async* {
    yield (s) => s.copyWith(status: TradesStatus.loading, failure: () => null);
    try {
      final page = await _repository.fetchPage();
      yield (s) => s.copyWith(
        status: TradesStatus.loaded,
        trades: page.trades,
        nextCursor: () => page.nextCursor,
      );
    } on Failure catch (failure) {
      yield (s) =>
          s.copyWith(status: TradesStatus.loadingError, failure: () => failure);
    }
  }, debugLabel: 'refresh');

  /// Loads the next page when the user gets near the end of the list.
  ///
  /// Scrolling calls this again and again. While a request is running, the lane
  /// skips the call. After a failure only [retry] sends a request, because
  /// otherwise every scroll would send one.
  Future<void> loadMore() {
    final TradesState(:failure, :nextCursor) = _state.value;
    if (failure != null || nextCursor == null) return Future.value();
    return _loadNextPage();
  }

  /// Repeats the request that has failed, if there is one.
  Future<void> retry() => switch (_state.value.status) {
    TradesStatus.loadingError => refresh(),
    TradesStatus.paginatingError => _loadNextPage(),
    TradesStatus.loading ||
    TradesStatus.loaded ||
    TradesStatus.paginating => Future.value(),
  };

  Future<void> _loadNextPage() => _pages.drop(() async* {
    yield (s) =>
        s.copyWith(status: TradesStatus.paginating, failure: () => null);
    try {
      final page = await _repository.fetchPage(after: _state.value.nextCursor);
      yield (s) => s.copyWith(
        status: TradesStatus.loaded,
        trades: [...s.trades, ...page.trades],
        nextCursor: () => page.nextCursor,
      );
    } on Failure catch (failure) {
      yield (s) => s.copyWith(
        status: TradesStatus.paginatingError,
        failure: () => failure,
      );
    }
  }, debugLabel: 'loadMore');

  Future<void> close() => _state.close();
}
