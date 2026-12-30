import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/domain/holding.dart';
import 'package:lane_store_demo/features/portfolio/widgets/balance_text.dart';
import 'package:lane_store_demo/widgets/symbol_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the [Holding] of the scope above.
class HoldingRow extends StatelessWidget {
  const HoldingRow({super.key});

  @override
  Widget build(BuildContext context) {
    final Holding(:instrument, :quantity, :value) = context.select(
      (Holding holding) => holding,
    );
    return ListTile(
      leading: SymbolAvatar(instrument.symbol),
      title: Text(instrument.symbol),
      subtitle: Text('$quantity shares of ${instrument.name}'),
      trailing: BalanceText(value, style: TextTheme.of(context).titleMedium),
    );
  }
}
