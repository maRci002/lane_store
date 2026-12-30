import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store_demo/data/simulated_market_feed.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/domain/market_feed.dart';
import 'package:lane_store_demo/domain/quote.dart';

const _tick = Duration(milliseconds: 1);

void main() {
  List<Quote> quotesOf(Iterable<FeedEvent> events) => [
    for (final event in events)
      if (event case QuoteReceived(:final quote)) quote,
  ];

  test('starts with every price, then changes one at a time', () async {
    final feed = SimulatedMarketFeed(isConnected: () => true, interval: _tick);
    final count = feed.instruments.length;

    final quotes = quotesOf(await feed.watch().take(count + 50).toList());

    expect(
      quotes.take(count).map((quote) => quote.symbol),
      feed.instruments.map((instrument) => instrument.symbol),
    );
    expect(quotes.take(count).map((quote) => quote.change), everyElement(0));
    final latest = {for (final quote in quotes) quote.symbol: quote};
    expect(latest.values.any((quote) => quote.change > 0), isTrue);
    expect(latest.values.any((quote) => quote.change < 0), isTrue);
  });

  test('reports a lost connection once, and then sends every price', () async {
    var isConnected = false;
    final feed = SimulatedMarketFeed(
      isConnected: () => isConnected,
      interval: _tick,
    );
    final events = <FeedEvent>[];
    final subscription = feed.watch().listen(events.add);

    await Future<void>.delayed(_tick * 50);
    expect(
      events.single,
      isA<ConnectionLost>().having((e) => e.failure, 'why', Failure.offline),
    );

    events.clear();
    isConnected = true;
    await Future<void>.delayed(_tick * 50);
    await subscription.cancel();
    expect(
      quotesOf(events).map((quote) => quote.symbol).toSet(),
      feed.instruments.map((instrument) => instrument.symbol).toSet(),
    );
  });

  test('keeps the prices for the next listener', () async {
    final feed = SimulatedMarketFeed(isConnected: () => true, interval: _tick);
    final count = feed.instruments.length;

    final before = quotesOf(await feed.watch().take(count + 50).toList());
    final after = quotesOf(await feed.watch().take(count).toList());

    final latest = {for (final quote in before) quote.symbol: quote};
    expect(after, latest.values);
  });
}
