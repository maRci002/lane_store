import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store_demo/data/simulated_server.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/domain/market_feed.dart';

void main() {
  late SimulatedServer server;

  setUp(() {
    server = SimulatedServer()..setLatency(Duration.zero);
    addTearDown(server.close);
  });

  testWidgets('a request takes as long as the latency', (tester) async {
    server.setLatency(const Duration(seconds: 3));
    var isDone = false;
    unawaited(server.trades.fetchPage().then((_) => isDone = true));

    await tester.pump(const Duration(milliseconds: 2999));
    expect(isDone, isFalse);
    await tester.pump(const Duration(milliseconds: 1));
    expect(isDone, isTrue);
  });

  test('requests fail until the failure is cleared', () async {
    server.setFailure(Failure.offline);
    await expectLater(server.trades.fetchPage(), throwsA(Failure.offline));

    server.setFailure(null);
    await expectLater(server.trades.fetchPage(), completes);
  });

  test('a held page waits for its release, the first page does not', () async {
    final first = await server.trades.fetchPage();
    server.setHoldsPages(true);
    var isDone = false;
    final next = server.trades.fetchPage(after: first.nextCursor);
    unawaited(next.then((_) => isDone = true));

    await server.trades.fetchPage();
    await pumpEventQueue();
    expect((isDone, server.state.value.heldPages), (false, 1));

    server.setHoldsPages(false);
    await next;
    expect((isDone, server.state.value.heldPages), (true, 0));
  });

  test('releasing the pages keeps holding the next ones', () async {
    server.setHoldsPages(true);
    final held = server.trades.fetchPage(after: '100');

    server.releasePages();
    await held;
    unawaited(server.trades.fetchPage(after: '100'));

    expect(server.state.value.heldPages, 1);
  });

  test('closing releases the held pages', () async {
    server.setHoldsPages(true);
    final held = server.trades.fetchPage(after: '100');

    unawaited(server.close());

    await expectLater(held, completes);
  });

  testWidgets('the price feed can be disconnected', (tester) async {
    final events = <FeedEvent>[];
    final subscription = server.market.watch().listen(events.add);

    await tester.pump(const Duration(seconds: 1));
    expect(events.last, isA<QuoteReceived>());

    server.setConnected(false);
    await tester.pump(const Duration(seconds: 1));
    expect(events.last, isA<ConnectionLost>());

    unawaited(subscription.cancel());
  });
}
