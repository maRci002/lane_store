import 'package:equatable/equatable.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/domain/instrument.dart';
import 'package:lane_store_demo/domain/market_feed.dart';
import 'package:lane_store_demo/domain/quote.dart';
import 'package:lane_store_demo/domain/value_getter.dart';

final class MarketsState extends Equatable {
  MarketsState({required List<Instrument> instruments})
    : this._(instruments: List.unmodifiable(instruments));

  const MarketsState._({
    required this.instruments,
    this.quotes = const {},
    this.failure,
  });

  final List<Instrument> instruments;

  /// The latest quotes by symbol. Empty until the first event.
  final Map<String, Quote> quotes;

  /// Why the prices are not live, or null if they are.
  final Failure? failure;

  /// The state after [event]. A lost connection keeps the last prices.
  MarketsState after(FeedEvent event) => switch (event) {
    QuoteReceived(:final quote) => _copyWith(
      quotes: {...quotes, quote.symbol: quote},
      failure: () => null,
    ),
    ConnectionLost(:final failure) => _copyWith(failure: () => failure),
  };

  MarketsState _copyWith({
    Map<String, Quote>? quotes,
    ValueGetter<Failure?>? failure,
  }) => MarketsState._(
    instruments: instruments,
    quotes: quotes == null ? this.quotes : Map.unmodifiable(quotes),
    failure: failure != null ? failure() : this.failure,
  );

  @override
  List<Object?> get props => [instruments, quotes, failure];
}
