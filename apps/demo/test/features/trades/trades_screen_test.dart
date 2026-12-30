import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/domain/trade_repository.dart';
import 'package:lane_store_demo/features/trades/trades_screen.dart';
import 'package:lane_store_demo/features/trades/widgets/next_page_status.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_trade_repository.dart';

void main() {
  late FakeTradeRepository repository;

  setUp(() => repository = FakeTradeRepository());

  Future<void> pumpScreen(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: TradesScreen(repository: repository)),
    ),
  );

  Future<void> answer(WidgetTester tester, TradePage page) async {
    repository.requests.last.reply.complete(page);
    await tester.pump();
    await tester.pump();
  }

  Future<void> fail(WidgetTester tester) async {
    repository.requests.last.reply.completeError(Failure.offline);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('the next page is loaded near the end of the list', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    await answer(tester, pageOf(100, 81));
    expect(find.text('20 loaded'), findsOneWidget);
    expect(find.text('Buy 1 AAPL'), findsWidgets);
    expect(repository.requests, hasLength(1));

    await tester.fling(find.byType(ListView), const Offset(0, -3000), 3000);
    await tester.pump(const Duration(milliseconds: 500));
    expect(repository.requests.map((request) => request.after), [null, '81']);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await answer(tester, pageOf(80, 61));
    expect(find.text('40 loaded'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('short pages are loaded until the screen is full', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tester.pump();

    await answer(tester, pageOf(12, 10));
    expect(repository.requests, hasLength(2));
    await answer(tester, pageOf(9, 7)); // There is still nothing to scroll.
    expect(repository.requests, hasLength(3));
    await answer(tester, pageOf(6, 1, isLastPage: true));

    expect(repository.requests, hasLength(3));
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pump();
    expect(find.text('There are no more trades.'), findsOneWidget);
  });

  testWidgets('a failed first page can be retried', (tester) async {
    await pumpScreen(tester);
    await tester.pump();
    await fail(tester);
    expect(find.text('You are offline.'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await answer(tester, pageOf(100, 81));

    expect(find.text('You are offline.'), findsNothing);
    expect(find.text('20 loaded'), findsOneWidget);
  });

  testWidgets('scrolling does not repeat a failed page, retry does', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tester.pump();
    await answer(tester, pageOf(100, 81));
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pump();
    await fail(tester);
    expect(find.text('You are offline.'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, 200));
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(repository.requests, hasLength(2));

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(repository.requests, hasLength(3));
  });

  testWidgets('a failed page has room for large text', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpScreen(tester);
    await tester.pump();

    await answer(tester, pageOf(9, 9));
    await fail(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pump();

    final text = tester.getRect(find.text('You are offline.'));
    final footer = tester.getRect(find.byType(NextPageStatus));
    expect(footer.top, lessThanOrEqualTo(text.top));
    expect(footer.bottom, greaterThanOrEqualTo(text.bottom));
  });

  testWidgets('a refreshed list starts at the top', (tester) async {
    await pumpScreen(tester);
    await tester.pump();
    await answer(tester, pageOf(100, 81));
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump();
    expect(find.textContaining('#100'), findsNothing);

    await tester.tap(find.byTooltip('Refresh'));
    await tester.pump();
    await answer(tester, pageOf(103, 84));

    expect(find.textContaining('#103'), findsOneWidget);
  });

  testWidgets('pulling the list down refreshes it', (tester) async {
    await pumpScreen(tester);
    await tester.pump();
    await answer(tester, pageOf(100, 81));

    await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1)); // The list springs back.
    await tester.pump(const Duration(seconds: 1)); // The indicator settles.
    expect(repository.requests, hasLength(2));

    await answer(tester, pageOf(103, 84));
    await tester.pumpAndSettle();
    expect(find.textContaining('#103'), findsOneWidget);
    expect(find.byType(RefreshProgressIndicator), findsNothing);
  });
}
