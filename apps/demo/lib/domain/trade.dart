import 'package:equatable/equatable.dart';

enum TradeSide { buy, sell }

/// A trade that was made on the market.
final class Trade extends Equatable {
  const Trade({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.time,
  });

  /// Counts up, so a newer trade has a higher one.
  final int id;

  final String symbol;
  final TradeSide side;
  final int quantity;

  /// The price of one share in cents.
  final int price;

  final DateTime time;

  @override
  List<Object?> get props => [id, symbol, side, quantity, price, time];
}
