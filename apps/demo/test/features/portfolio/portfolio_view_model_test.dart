import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store_demo/data/instruments.dart';
import 'package:lane_store_demo/domain/holding.dart';
import 'package:lane_store_demo/features/portfolio/portfolio_view_model.dart';

const _holdings = [
  Holding(apple, quantity: 1, price: 100),
  Holding(nike, quantity: 2, price: 200),
  Holding(tesla, quantity: 3, price: 300),
];

void main() {
  late PortfolioViewModel viewModel;

  setUp(() {
    viewModel = PortfolioViewModel(_holdings);
    addTearDown(viewModel.close);
  });

  List<String> symbols() => [
    for (final holding in viewModel.state.value.holdings)
      holding.instrument.symbol,
  ];

  test('a holding can be moved down and up', () {
    viewModel.move(0, 2);
    expect(symbols(), ['NKE', 'TSLA', 'AAPL']);

    viewModel.move(1, 0);
    expect(symbols(), ['TSLA', 'NKE', 'AAPL']);
  });

  test('hiding the balances keeps the order, the total stays the same', () {
    viewModel
      ..move(0, 2)
      ..toggleBalances();

    final state = viewModel.state.value;
    expect((state.hidesBalances, state.totalValue), (true, 1400));
    expect(symbols(), ['NKE', 'TSLA', 'AAPL']);
  });

  test('nobody else can change the list', () {
    viewModel.move(0, 1);

    expect(viewModel.state.value.holdings.clear, throwsUnsupportedError);
  });

  test('changing the list that the view model was given has no effect', () {
    final holdings = [..._holdings];
    viewModel = PortfolioViewModel(holdings);
    addTearDown(viewModel.close);

    holdings.clear();

    expect(symbols(), ['AAPL', 'NKE', 'TSLA']);
  });

  test('hiding the balances does not copy the list', () {
    final holdings = viewModel.state.value.holdings;

    viewModel.toggleBalances();

    expect(viewModel.state.value.holdings, same(holdings));
  });
}
