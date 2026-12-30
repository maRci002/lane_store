import 'package:lane_store/lane_store.dart';
import 'package:lane_store_demo/domain/market_feed.dart';
import 'package:lane_store_demo/features/markets/markets_state.dart';

final class MarketsViewModel {
  MarketsViewModel(this._feed, {LaneObserver? observer})
    : _state = Store(
        MarketsState(instruments: _feed.instruments),
        observer: observer,
      );

  final MarketFeed _feed;
  final Store<MarketsState> _state;
  late final _prices = Lane(_state, debugLabel: 'prices');

  Readable<MarketsState> get state => _state;

  /// Follows the prices until it is called again or the view model is closed.
  ///
  /// The returned future completes only then, and not with the first price.
  Future<void> watchPrices() => _prices.restart(
    () => _feed.watch().map(
      (event) =>
          (s) => s.after(event),
    ),
    debugLabel: 'watch',
  );

  Future<void> close() => _state.close();
}
