import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/domain/trade.dart';
import 'package:lane_store_demo/widgets/format.dart';
import 'package:lane_store_demo/widgets/symbol_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the [Trade] of the scope above.
class TradeRow extends StatelessWidget {
  const TradeRow({super.key});

  @override
  Widget build(BuildContext context) {
    final Trade(:id, :symbol, :side, :quantity, :price, :time) = context.select(
      (Trade trade) => trade,
    );
    final verb = switch (side) {
      TradeSide.buy => 'Buy',
      TradeSide.sell => 'Sell',
    };
    return ListTile(
      leading: SymbolAvatar(symbol),
      title: Text('$verb $quantity $symbol'),
      subtitle: Text('#$id · ${formatTime(time)}'),
      trailing: Text(
        formatMoney(price),
        style: TextTheme.of(context).titleMedium,
      ),
    );
  }
}
