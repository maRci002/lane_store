import 'dart:math';

import 'package:lane_store_demo/data/instruments.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/domain/instrument.dart';
import 'package:lane_store_demo/domain/market_feed.dart';
import 'package:lane_store_demo/domain/quote.dart';

/// Changes a random price at every tick.
///
/// The prices are kept while nobody listens. The same seed always gives the same
/// prices.
final class SimulatedMarketFeed implements MarketFeed {
  SimulatedMarketFeed({
    required this._isConnected,
    this._interval = const Duration(milliseconds: 250),
    int seed = 1,
  }) : _random = Random(seed);

  final bool Function() _isConnected;
  final Duration _interval;
  final Random _random;

  final List<Quote> _quotes = [
    for (final (instrument, close) in previousCloses)
      Quote(symbol: instrument.symbol, price: close, previousClose: close),
  ];

  @override
  final List<Instrument> instruments = [
    for (final (instrument, _) in previousCloses) instrument,
  ];

  @override
  Stream<FeedEvent> watch() {
    bool? wasConnected; // Null until the first tick.
    return Stream<void>.periodic(_interval).expand((_) {
      final isConnected = _isConnected();
      final hasChanged = isConnected != wasConnected;
      wasConnected = isConnected;
      if (!hasChanged) return [if (isConnected) QuoteReceived(_moveOne())];
      return isConnected
          ? _quotes.map(QuoteReceived.new).toList()
          : const [ConnectionLost(Failure.offline)];
    });
  }

  Quote _moveOne() {
    final index = _random.nextInt(_quotes.length);
    final Quote(:symbol, :price, :previousClose) = _quotes[index];
    // Up to 0.4% in either direction.
    final step = (price * 0.008 * (_random.nextDouble() - 0.5)).round();
    return _quotes[index] = Quote(
      symbol: symbol,
      price: price + step,
      previousClose: previousClose,
    );
  }
}
