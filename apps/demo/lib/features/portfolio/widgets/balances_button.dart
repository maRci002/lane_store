import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/features/portfolio/portfolio_state.dart';
import 'package:lane_store_demo/features/portfolio/portfolio_view_model.dart';
import 'package:material_ui/material_ui.dart';

/// Hides or shows every balance.
class BalancesButton extends StatelessWidget {
  const BalancesButton({super.key});

  @override
  Widget build(BuildContext context) {
    final isHidden = context.select((PortfolioState s) => s.hidesBalances);
    return IconButton(
      tooltip: isHidden ? 'Show balances' : 'Hide balances',
      icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
      onPressed: () => context.read<PortfolioViewModel>().toggleBalances(),
    );
  }
}
