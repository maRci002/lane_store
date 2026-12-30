import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store_demo/data/instruments.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/domain/market_feed.dart';
import 'package:lane_store_demo/features/markets/markets_view_model.dart';

import 'fake_market_feed.dart';

void main() {
  late FakeMarketFeed feed;
  late MarketsViewModel viewModel;

  setUp(() {
    feed = FakeMarketFeed();
    viewModel = MarketsViewModel(feed);
    addTearDown(viewModel.close);
  });

  test('a new price replaces only its own quote', () {
    unawaited(viewModel.watchPrices());
    feed
      ..sendPrice(apple, 10000)
      ..sendPrice(nike, 20000)
      ..sendPrice(apple, 10100);

    final quotes = viewModel.state.value.quotes;
    expect(quotes.map((symbol, quote) => MapEntry(symbol, quote.price)), {
      'AAPL': 10100,
      'NKE': 20000,
    });
  });

  test('a lost connection keeps the prices until the next one', () {
    unawaited(viewModel.watchPrices());
    feed
      ..sendPrice(apple, 10000)
      ..send(const ConnectionLost(Failure.offline));

    final offline = viewModel.state.value;
    expect(offline.failure, Failure.offline);
    expect(offline.quotes['AAPL']?.price, 10000);

    feed.sendPrice(apple, 10100);
    expect(viewModel.state.value.failure, isNull);
  });

  test('watching again leaves a single connection', () async {
    final first = viewModel.watchPrices();
    unawaited(viewModel.watchPrices());

    await expectLater(first, completes);
    expect(feed.connections, 1);
  });

  test('closing disconnects the feed', () async {
    final watch = viewModel.watchPrices();

    unawaited(viewModel.close());

    expect(feed.connections, 0);
    await expectLater(watch, completes);
  });

  test('nobody else can change the quotes', () {
    unawaited(viewModel.watchPrices());
    feed.sendPrice(apple, 10000);

    expect(viewModel.state.value.quotes.clear, throwsUnsupportedError);
  });

  test('nobody else can change the instruments', () {
    expect(viewModel.state.value.instruments.clear, throwsUnsupportedError);

    feed.instruments.clear();

    expect(viewModel.state.value.instruments, [apple, nike]);
  });
}
