import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/domain/instrument.dart';
import 'package:lane_store_demo/domain/quote.dart';

/// A live source of prices.
abstract interface class MarketFeed {
  /// The instruments that the feed has prices for.
  List<Instrument> get instruments;

  /// Connects when the stream gets a listener, and disconnects when the listener
  /// cancels.
  ///
  /// The first events bring the price of every instrument. A lost connection is
  /// an event and not an error, because the feed goes on: it reconnects by
  /// itself, and then sends every price again.
  Stream<FeedEvent> watch();
}

/// What a [MarketFeed] reports.
sealed class FeedEvent {
  const FeedEvent();
}

/// A price has changed. This also means that the feed is connected.
final class QuoteReceived extends FeedEvent {
  const QuoteReceived(this.quote);

  final Quote quote;
}

/// The prices are not live any more.
final class ConnectionLost extends FeedEvent {
  const ConnectionLost(this.failure);

  final Failure failure;
}
