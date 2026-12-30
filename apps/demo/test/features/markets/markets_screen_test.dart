import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store_demo/data/instruments.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/domain/market_feed.dart';
import 'package:lane_store_demo/features/markets/markets_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_market_feed.dart';

void main() {
  late FakeMarketFeed feed;

  setUp(() => feed = FakeMarketFeed());

  Future<void> pumpScreen(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: MarketsScreen(feed: feed)),
    ),
  );

  testWidgets('a new price rebuilds only its own row', (tester) async {
    await pumpScreen(tester);
    expect(find.text('Connecting…'), findsOneWidget);
    expect(find.text('Apple · built 1×'), findsOneWidget);

    feed
      ..sendPrice(apple, 10000)
      ..sendPrice(nike, 20000);
    await tester.pump();
    feed.sendPrice(apple, 10120);
    await tester.pump();

    expect(find.text('Live'), findsOneWidget);
    expect(find.text(r'$101.20'), findsOneWidget);
    expect(find.text('+1.20%'), findsOneWidget);
    expect(find.text('Apple · built 3×'), findsOneWidget);
    expect(find.text('Nike · built 2×'), findsOneWidget);
  });

  testWidgets('a lost connection keeps the last prices on the screen', (
    tester,
  ) async {
    await pumpScreen(tester);
    feed
      ..sendPrice(apple, 10000)
      ..send(const ConnectionLost(Failure.offline));
    await tester.pump();

    expect(find.text('You are offline.'), findsOneWidget);
    expect(find.text('These are the last known prices.'), findsOneWidget);
    expect(find.text(r'$100.00'), findsOneWidget);
  });

  testWidgets('a row has room for large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpScreen(tester);

    feed.sendPrice(apple, 10000);
    await tester.pump(); // An overflow would fail the test.

    expect(find.text(r'$100.00'), findsOneWidget);
  });

  testWidgets('leaving the screen disconnects the feed', (tester) async {
    await pumpScreen(tester);
    expect(feed.connections, 1);

    await tester.pumpWidget(const SizedBox());

    expect(feed.connections, 0);
  });
}
