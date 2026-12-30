import 'dart:async';

import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/features/trades/trades_state.dart';
import 'package:lane_store_demo/features/trades/trades_view_model.dart';
import 'package:lane_store_demo/features/trades/widgets/next_page_status.dart';
import 'package:lane_store_demo/features/trades/widgets/trade_row.dart';
import 'package:material_ui/material_ui.dart';

class TradeList extends StatelessWidget {
  const TradeList({super.key});

  @override
  Widget build(BuildContext context) {
    final trades = context.select((TradesState s) => s.trades);
    // This comes while the user scrolls. [NextPageStatus] covers the case when
    // the list does not fill the screen, so that there is nothing to scroll.
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 300) {
          unawaited(context.read<TradesViewModel>().loadMore());
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: () => context.read<TradesViewModel>().refresh(),
        child: ListView.builder(
          // Newer trades after a refresh start the list at the top again.
          key: ValueKey(trades.firstOrNull),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: trades.length + 1,
          itemBuilder: (_, index) => index < trades.length
              ? ValueScope(value: trades[index], child: const TradeRow())
              // A new list gets a new state, which loads the next page.
              : NextPageStatus(key: ObjectKey(trades)),
        ),
      ),
    );
  }
}
