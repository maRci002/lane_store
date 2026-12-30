import 'package:equatable/equatable.dart';

/// The latest price of an instrument.
///
/// Every price of the app is a whole number of cents, because a double cannot
/// hold most decimal fractions exactly.
final class Quote extends Equatable {
  const Quote({
    required this.symbol,
    required this.price,
    required this.previousClose,
  });

  final String symbol;
  final int price;
  final int previousClose;

  /// How far the price is from the previous close, such as 0.012 for +1.2%.
  double get change => price / previousClose - 1;

  @override
  List<Object?> get props => [symbol, price, previousClose];
}
