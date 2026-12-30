import 'package:lane_store_demo/features/portfolio/widgets/balances_button.dart';
import 'package:lane_store_demo/features/portfolio/widgets/holding_list.dart';
import 'package:lane_store_demo/features/portfolio/widgets/total_value.dart';
import 'package:material_ui/material_ui.dart';

/// Shows what the user owns, in an order that can be changed.
class PortfolioScreen extends StatelessWidget {
  const PortfolioScreen({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      ListTile(
        title: Text('Total value'),
        subtitle: TotalValue(),
        trailing: BalancesButton(),
      ),
      Expanded(child: HoldingList()),
    ],
  );
}
