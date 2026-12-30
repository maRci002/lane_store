import 'dart:async';

import 'package:lane_store/lane_store.dart';
import 'package:lane_store_demo/data/simulated_market_feed.dart';
import 'package:lane_store_demo/data/simulated_server_state.dart';
import 'package:lane_store_demo/data/simulated_trade_repository.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/domain/market_feed.dart';
import 'package:lane_store_demo/domain/trade_repository.dart';

/// Stands in for the server, and can make it slow, faulty or unreachable.
///
/// It outlives the screens, as a real server would.
final class SimulatedServer {
  final _state = Store(const SimulatedServerState());

  final List<Completer<void>> _heldPages = [];

  late final TradeRepository trades = SimulatedTradeRepository(_request);

  late final MarketFeed market = SimulatedMarketFeed(
    isConnected: () => _state.value.isConnected,
  );

  Readable<SimulatedServerState> get state => _state;

  void setLatency(Duration latency) =>
      _state.update((s) => s.copyWith(latency: latency));

  /// Makes every request fail with [failure], or succeed if it is null.
  void setFailure(Failure? failure) =>
      _state.update((s) => s.copyWith(failure: () => failure));

  /// Connects or disconnects the price feed.
  void setConnected(bool isConnected) =>
      _state.update((s) => s.copyWith(isConnected: isConnected));

  /// Makes the requests for a next page wait, or releases them.
  ///
  /// This leaves time to refresh the list or to leave the screen while a page
  /// is still on its way.
  void setHoldsPages(bool holdsPages) {
    _state.update((s) => s.copyWith(holdsPages: holdsPages));
    if (!holdsPages) releasePages();
  }

  /// Lets the waiting pages go on. The next ones have to wait again.
  void releasePages() {
    if (_heldPages.isEmpty) return;
    for (final page in _heldPages) {
      page.complete();
    }
    _heldPages.clear();
    _state.update((s) => s.copyWith(heldPages: 0));
  }

  Future<void> close() {
    releasePages();
    return _state.close();
  }

  Future<void> _request({required bool isNextPage}) async {
    if (isNextPage && _state.value.holdsPages) {
      final released = Completer<void>();
      _heldPages.add(released);
      _state.update((s) => s.copyWith(heldPages: s.heldPages + 1));
      await released.future;
    }
    await Future<void>.delayed(_state.value.latency);
    final failure = _state.value.failure;
    if (failure != null) throw failure;
  }
}
