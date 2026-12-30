import 'package:lane_store/lane_store.dart';
import 'package:lane_store_demo/domain/holding.dart';
import 'package:lane_store_demo/features/portfolio/portfolio_state.dart';

final class PortfolioViewModel {
  PortfolioViewModel(List<Holding> holdings)
    : _state = Store(PortfolioState(holdings: holdings));

  final Store<PortfolioState> _state;

  Readable<PortfolioState> get state => _state;

  /// Moves a holding to another place in the list.
  ///
  /// The widgets hear about it before this returns, so the list is never drawn
  /// in the old order after a drop.
  void move(int from, int to) => _state.update((s) {
    final holdings = [...s.holdings];
    holdings.insert(to, holdings.removeAt(from));
    return s.copyWith(holdings: holdings);
  });

  void toggleBalances() =>
      _state.update((s) => s.copyWith(hidesBalances: !s.hidesBalances));

  Future<void> close() => _state.close();
}
