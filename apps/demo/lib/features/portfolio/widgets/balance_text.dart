import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/features/portfolio/portfolio_state.dart';
import 'package:lane_store_demo/widgets/format.dart';
import 'package:material_ui/material_ui.dart';

/// An amount that can be hidden.
class BalanceText extends StatelessWidget {
  const BalanceText(this.cents, {this.style, super.key});

  final int cents;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final isHidden = context.select((PortfolioState s) => s.hidesBalances);
    return isHidden
        ? Text('••••••', style: style, semanticsLabel: 'Hidden')
        : Text(formatMoney(cents), style: style);
  }
}
