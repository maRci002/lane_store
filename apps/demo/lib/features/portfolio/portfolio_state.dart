import 'package:equatable/equatable.dart';
import 'package:lane_store_demo/domain/holding.dart';

final class PortfolioState extends Equatable {
  PortfolioState({required List<Holding> holdings})
    : this._(holdings: List.unmodifiable(holdings));

  const PortfolioState._({required this.holdings, this.hidesBalances = false});

  /// In the order that the user has chosen.
  final List<Holding> holdings;

  /// Whether every amount is hidden, for example on a train.
  final bool hidesBalances;

  /// In cents.
  int get totalValue =>
      holdings.fold(0, (total, holding) => total + holding.value);

  PortfolioState copyWith({List<Holding>? holdings, bool? hidesBalances}) =>
      PortfolioState._(
        holdings: holdings == null
            ? this.holdings
            : List.unmodifiable(holdings),
        hidesBalances: hidesBalances ?? this.hidesBalances,
      );

  @override
  List<Object?> get props => [holdings, hidesBalances];
}
