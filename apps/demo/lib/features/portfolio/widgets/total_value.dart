import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/features/portfolio/portfolio_state.dart';
import 'package:lane_store_demo/features/portfolio/widgets/balance_text.dart';
import 'package:material_ui/material_ui.dart';

class TotalValue extends StatelessWidget {
  const TotalValue({super.key});

  @override
  Widget build(BuildContext context) => BalanceText(
    context.select((PortfolioState s) => s.totalValue),
    style: TextTheme.of(context).headlineMedium,
  );
}
