import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/features/markets/markets_state.dart';
import 'package:lane_store_demo/features/markets/widgets/quote_row.dart';
import 'package:material_ui/material_ui.dart';

class QuoteList extends StatelessWidget {
  const QuoteList({super.key});

  @override
  Widget build(BuildContext context) {
    final instruments = context.select((MarketsState s) => s.instruments);
    return ListView.builder(
      itemCount: instruments.length,
      itemBuilder: (_, index) => QuoteRow(instruments[index]),
    );
  }
}
