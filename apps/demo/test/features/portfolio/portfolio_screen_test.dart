import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store_demo/data/instruments.dart';
import 'package:lane_store_demo/domain/holding.dart';
import 'package:lane_store_demo/features/portfolio/portfolio_screen.dart';
import 'package:lane_store_demo/features/portfolio/portfolio_view_model.dart';
import 'package:material_ui/material_ui.dart';

const _holdings = [
  Holding(apple, quantity: 1, price: 100),
  Holding(nike, quantity: 2, price: 200),
  Holding(tesla, quantity: 3, price: 300),
];

void main() {
  late PortfolioViewModel viewModel;

  Future<void> pumpScreen(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: ViewModelScope(
        create: () => viewModel = PortfolioViewModel(_holdings),
        source: (vm) => vm.state,
        close: (vm) => vm.close(),
        child: const Scaffold(body: PortfolioScreen()),
      ),
    ),
  );

  Finder handleOf(String symbol) => find.descendant(
    of: find.ancestor(of: find.text(symbol), matching: find.byType(Row)),
    matching: find.byIcon(Icons.drag_handle),
  );

  testWidgets('a row can be dragged by its handle', (tester) async {
    await pumpScreen(tester);

    final distance =
        tester.getCenter(find.text('TSLA')) -
        tester.getCenter(find.text('AAPL'));
    await tester.timedDrag(
      handleOf('AAPL').first,
      distance,
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();

    double y(String symbol) => tester.getCenter(find.text(symbol)).dy;
    expect(y('NKE'), lessThan(y('TSLA')));
    expect(y('TSLA'), lessThan(y('AAPL')));
  });

  testWidgets('the button hides every balance and shows it again', (
    tester,
  ) async {
    await pumpScreen(tester);
    final amounts = find.textContaining(r'$');
    expect(amounts, findsNWidgets(4));

    await tester.tap(find.byTooltip('Hide balances'));
    await tester.pump();
    expect(amounts, findsNothing);

    await tester.tap(find.byTooltip('Show balances'));
    await tester.pump();
    expect(amounts, findsNWidgets(4));
  });

  testWidgets('a row that is being dragged is hidden too', (tester) async {
    await pumpScreen(tester);
    final drag = await tester.startGesture(
      tester.getCenter(handleOf('AAPL').first),
    );
    await drag.moveBy(const Offset(0, 30));
    await tester.pump(const Duration(milliseconds: 300));

    viewModel.toggleBalances();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('AAPL'), findsOneWidget);
    expect(find.textContaining(r'$'), findsNothing);
    await drag.up();
    await tester.pumpAndSettle();
  });
}
