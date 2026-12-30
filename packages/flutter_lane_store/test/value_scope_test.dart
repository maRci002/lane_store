import 'package:flutter/widgets.dart';
import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:flutter_test/flutter_test.dart';

final class Trade {
  const Trade(this.symbol, this.price);

  final String symbol;
  final int price;
}

// The widgets below are const, so they log their builds here.
final builds = <String>[];

class TradeRow extends StatelessWidget {
  const TradeRow({super.key});

  @override
  Widget build(BuildContext context) {
    builds.add('row');
    return const Row(children: [TradeSymbol(), TradePrice()]);
  }
}

class TradeSymbol extends StatelessWidget {
  const TradeSymbol({super.key});

  @override
  Widget build(BuildContext context) {
    final symbol = context.select((Trade trade) => trade.symbol);
    builds.add(symbol);
    return Text(symbol);
  }
}

class TradePrice extends StatelessWidget {
  const TradePrice({super.key});

  @override
  Widget build(BuildContext context) {
    final price = context.select((Trade trade) => trade.price);
    builds.add('$price');
    return Text('$price');
  }
}

Widget tradeList(List<Trade> trades) => Directionality(
  textDirection: TextDirection.ltr,
  child: ListView.builder(
    itemCount: trades.length,
    itemBuilder: (_, index) =>
        ValueScope(value: trades[index], child: const TradeRow()),
  ),
);

void main() {
  setUp(builds.clear);

  testWidgets('a new page does not rebuild the rows above it', (tester) async {
    final page = [const Trade('AAPL', 1), const Trade('MSFT', 2)];
    await tester.pumpWidget(tradeList(page));
    expect(builds, ['row', 'AAPL', '1', 'row', 'MSFT', '2']);
    builds.clear();

    await tester.pumpWidget(tradeList([...page, const Trade('GOOG', 3)]));

    expect(builds, ['row', 'GOOG', '3']);
  });

  testWidgets('only the changed part of a row is rebuilt', (tester) async {
    await tester.pumpWidget(tradeList([const Trade('AAPL', 1)]));
    builds.clear();

    await tester.pumpWidget(tradeList([const Trade('AAPL', 2)]));

    expect(builds, ['2']);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('a dragged row keeps its value', (tester) async {
    const trades = [Trade('AAPL', 1), Trade('MSFT', 2)];
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (_, _) => Overlay.wrap(
          child: ReorderableList(
            itemCount: trades.length,
            itemBuilder: (_, index) => ValueScope(
              key: ValueKey(trades[index].symbol),
              value: trades[index],
              child: ReorderableDragStartListener(
                index: index,
                child: const TradeRow(),
              ),
            ),
            onReorderItem: (_, _) {},
          ),
        ),
      ),
    );

    // During the drag, Flutter shows the row in the overlay, outside the list.
    final drag = await tester.startGesture(tester.getCenter(find.text('AAPL')));
    await drag.moveBy(const Offset(0, 20));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(
      find.descendant(
        of: find.byType(ReorderableList),
        matching: find.text('AAPL'),
      ),
      findsNothing,
    );
    expect(find.text('AAPL'), findsOneWidget);
    await drag.up();
    await tester.pumpAndSettle();
  });

  testWidgets('the nearest value of a type wins', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: ValueScope(
          value: Trade('AAPL', 1),
          child: ValueScope(value: Trade('MSFT', 2), child: TradeSymbol()),
        ),
      ),
    );

    expect(find.text('MSFT'), findsOneWidget);
  });
}
