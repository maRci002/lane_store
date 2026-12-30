import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/domain/instrument.dart';
import 'package:lane_store_demo/features/markets/markets_state.dart';
import 'package:lane_store_demo/features/markets/widgets/quote_price.dart';
import 'package:lane_store_demo/widgets/symbol_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the price of an instrument, and how many times the row was built.
///
/// The number shows that a new price rebuilds its own row, and no other.
class QuoteRow extends StatefulWidget {
  const QuoteRow(this.instrument, {super.key});

  final Instrument instrument;

  @override
  State<QuoteRow> createState() => _QuoteRowState();
}

class _QuoteRowState extends State<QuoteRow> {
  int _builds = 0;

  @override
  Widget build(BuildContext context) {
    _builds++;
    final Instrument(:symbol, :name) = widget.instrument;
    final quote = context.select((MarketsState s) => s.quotes[symbol]);
    return Row(
      children: [
        Expanded(
          child: ListTile(
            leading: SymbolAvatar(symbol),
            title: Text(symbol),
            subtitle: Text('$name · built $_builds×'),
          ),
        ),
        // The trailing widget of the tile could not grow with large text.
        if (quote != null)
          Padding(
            padding: const EdgeInsets.only(right: 24),
            child: QuotePrice(quote),
          ),
      ],
    );
  }
}
