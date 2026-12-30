import 'package:lane_store_demo/domain/quote.dart';
import 'package:lane_store_demo/features/markets/widgets/change_text.dart';
import 'package:lane_store_demo/widgets/format.dart';
import 'package:material_ui/material_ui.dart';

class QuotePrice extends StatelessWidget {
  const QuotePrice(this.quote, {super.key});

  final Quote quote;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(formatMoney(quote.price), style: TextTheme.of(context).titleMedium),
      ChangeText(quote.change),
    ],
  );
}
