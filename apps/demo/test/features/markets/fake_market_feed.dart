import 'dart:async';

import 'package:lane_store_demo/data/instruments.dart';
import 'package:lane_store_demo/domain/instrument.dart';
import 'package:lane_store_demo/domain/market_feed.dart';
import 'package:lane_store_demo/domain/quote.dart';

/// Sends only what the test tells it to.
final class FakeMarketFeed implements MarketFeed {
  final Set<StreamController<FeedEvent>> _connections = {};

  int get connections => _connections.length;

  @override
  final List<Instrument> instruments = [apple, nike];

  @override
  Stream<FeedEvent> watch() {
    final connection = StreamController<FeedEvent>(sync: true);
    connection
      ..onListen = (() => _connections.add(connection))
      ..onCancel = (() => _connections.remove(connection));
    return connection.stream;
  }

  void send(FeedEvent event) {
    for (final connection in _connections) {
      connection.add(event);
    }
  }

  void sendPrice(Instrument instrument, int price) => send(
    QuoteReceived(
      Quote(symbol: instrument.symbol, price: price, previousClose: 10000),
    ),
  );
}
