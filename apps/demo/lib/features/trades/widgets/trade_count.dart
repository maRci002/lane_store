import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/features/trades/trades_state.dart';
import 'package:material_ui/material_ui.dart';

class TradeCount extends StatelessWidget {
  const TradeCount({super.key});

  @override
  Widget build(BuildContext context) =>
      Text('${context.select((TradesState s) => s.trades.length)} loaded');
}
