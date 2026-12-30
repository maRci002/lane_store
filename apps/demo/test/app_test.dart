import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store_demo/app.dart';
import 'package:material_ui/material_ui.dart';

const _latency = Duration(milliseconds: 500);

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(400, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const TicklaneApp());
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pump();
    await tester.pump(_latency);
    await tester.pump();
  }

  testWidgets('every tab shows its screen', (tester) async {
    await pumpApp(tester);
    expect(find.text('Total value'), findsOneWidget);

    await openTab(tester, 'Markets');
    expect(find.text('Live'), findsOneWidget);

    await openTab(tester, 'Trades');
    expect(find.text('20 loaded'), findsOneWidget);
  });

  testWidgets('the order of the holdings survives another tab', (tester) async {
    await pumpApp(tester);
    double y(String symbol) => tester.getCenter(find.text(symbol)).dy;
    final distance = y('MSFT') - y('AAPL');
    expect(distance, isPositive);

    await tester.timedDrag(
      find.byIcon(Icons.drag_handle).first,
      Offset(0, distance),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    await openTab(tester, 'Markets');
    expect(find.text('Live'), findsOneWidget);
    await openTab(tester, 'Portfolio');

    expect(y('MSFT'), lessThan(y('AAPL')));
  });
}
