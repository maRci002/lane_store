import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/data/simulated_server.dart';
import 'package:lane_store_demo/features/home/home_tab.dart';
import 'package:lane_store_demo/features/markets/markets_screen.dart';
import 'package:lane_store_demo/features/portfolio/portfolio_screen.dart';
import 'package:lane_store_demo/features/simulation/activity_log.dart';
import 'package:lane_store_demo/features/trades/trades_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Connects the screen of a tab to the simulated server.
///
/// Only the open tab is in the tree. So leaving the markets or the trades closes
/// their view model, which ends the price feed or a running request.
class TabContent extends StatelessWidget {
  const TabContent(this.tab, {super.key});

  final HomeTab tab;

  @override
  Widget build(BuildContext context) {
    final server = context.read<SimulatedServer>();
    final observer = context.read<ActivityLog>().record;
    return switch (tab) {
      HomeTab.portfolio => const PortfolioScreen(),
      HomeTab.markets => MarketsScreen(feed: server.market, observer: observer),
      HomeTab.trades => TradesScreen(
        repository: server.trades,
        observer: observer,
      ),
    };
  }
}
