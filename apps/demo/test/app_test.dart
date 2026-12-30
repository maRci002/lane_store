import 'package:flutter/services.dart';
import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store_demo/app.dart';
import 'package:lane_store_demo/features/home/home_screen.dart';
import 'package:lane_store_demo/features/simulation/activity_log.dart';
import 'package:lane_store_demo/features/simulation/log_entry.dart';
import 'package:lane_store_demo/features/simulation/simulation_panel.dart';
import 'package:material_ui/material_ui.dart';

const _latency = Duration(milliseconds: 500);

void main() {
  Future<void> pumpApp(
    WidgetTester tester, {
    Size size = const Size(400, 900),
  }) async {
    tester.view
      ..physicalSize = size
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

  Future<void> openPanel(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Simulation'));
    await tester.pump();
  }

  Future<void> toggle(WidgetTester tester, String setting) async {
    await tester.tap(find.widgetWithText(SwitchListTile, setting));
    await tester.pump();
  }

  /// Holds the next page, and scrolls until the trades screen requests it.
  Future<void> holdPage(WidgetTester tester) async {
    await toggle(tester, 'Hold the next page');
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pump(); // The list reports how far it was scrolled.
    await tester.pump();
    expect(find.textContaining('Waiting: 1.'), findsOneWidget);
  }

  /// The activity log without the times, the newest entry first.
  List<String> log(WidgetTester tester) => [
    for (final LogEntry(:lane, :operation, :event)
        in tester
            .element(find.byType(HomeScreen))
            .read<ActivityLog>()
            .entries
            .value)
      '$lane/$operation ${event.name}',
  ];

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

  testWidgets('a page held during a refresh does not get into the new list', (
    tester,
  ) async {
    await pumpApp(tester);
    await openTab(tester, 'Trades');
    await openPanel(tester);
    await holdPage(tester);

    await tester.tap(find.byTooltip('Refresh'));
    await tester.pump(_latency);
    await tester.pump();
    await toggle(tester, 'Hold the next page'); // Lets the page arrive.
    await tester.pump(_latency);
    await tester.pumpAndSettle();

    expect(find.textContaining('Waiting'), findsNothing);
    expect(find.text('20 loaded'), findsOneWidget);
    expect(log(tester).take(5), [
      'pages/refresh completed',
      'pages/refresh started',
      'pages/loadMore replaced',
      'pages/loadMore dropped',
      'pages/loadMore started',
    ]);
  });

  testWidgets('leaving the trades releases a held page', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Trades');
    await openPanel(tester);
    await holdPage(tester);
    await openTab(tester, 'Trades'); // Already open, so nothing happens.
    expect(find.textContaining('Waiting: 1.'), findsOneWidget);

    await openTab(tester, 'Portfolio');

    expect(find.textContaining('Waiting'), findsNothing);
    expect(log(tester).first, 'pages/loadMore closed');
  });

  testWidgets('a lost connection keeps the prices, and leaving closes the '
      'feed', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Markets');
    await openPanel(tester);
    final prices = find.textContaining(r'$');
    final count = tester.widgetList(prices).length;
    expect(count, isPositive);

    await toggle(tester, 'Connect the price feed');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('You are offline.'), findsOneWidget);
    expect(prices, findsNWidgets(count));

    await toggle(tester, 'Connect the price feed');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Live'), findsOneWidget);
    expect(log(tester), ['prices/watch started']);

    await openTab(tester, 'Portfolio');
    expect(log(tester).first, 'prices/watch closed');
  });

  testWidgets('failing requests can be retried once they succeed', (
    tester,
  ) async {
    await pumpApp(tester);
    await openPanel(tester);
    await tester.tap(find.text('Timeout'));
    await openTab(tester, 'Trades');
    expect(find.text('The server did not answer in time.'), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.tap(find.text('Retry'));
    await tester.pump(_latency);
    await tester.pumpAndSettle();

    expect(find.text('20 loaded'), findsOneWidget);
  });

  testWidgets('a wide window shows the panel beside the screen', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(1200, 800));
    final panel = find.byType(SimulationPanel);
    expect(
      tester.getTopLeft(panel).dx,
      greaterThan(tester.getTopRight(find.text('AAPL')).dx),
    );

    await openPanel(tester); // The same button closes it.
    expect(panel, findsNothing);
  });

  testWidgets('a phone on its side shows the panel beside the screen', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(667, 375));
    final panel = find.byType(SimulationPanel);
    expect(panel, findsNothing);

    await openPanel(tester);

    expect(
      tester.getTopLeft(panel).dx,
      greaterThan(tester.getTopRight(find.text('AAPL')).dx),
    );
  });

  testWidgets(
    'page down scrolls the screen while the panel is open',
    (tester) async {
      await pumpApp(tester);
      await openPanel(tester);
      expect(find.text('AAPL').hitTestable(), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pumpAndSettle();

      expect(find.text('AAPL').hitTestable(), findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('the panel stays clear of the buttons at the side of a phone', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(right: 48);
    await pumpApp(tester, size: const Size(915, 412));

    expect(tester.getTopRight(find.byType(SimulationPanel)).dx, 915 - 48);
  });
}
