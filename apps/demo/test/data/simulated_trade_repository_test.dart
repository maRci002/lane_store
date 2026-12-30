import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store_demo/data/simulated_trade_repository.dart';
import 'package:lane_store_demo/domain/failure.dart';

void main() {
  Future<void> succeed({required bool isNextPage}) async {}

  test('the pages follow each other without a gap, down to the last', () async {
    final repository = SimulatedTradeRepository(succeed);

    var page = await repository.fetchPage();
    final trades = [...page.trades];
    while (page.nextCursor != null) {
      page = await repository.fetchPage(after: page.nextCursor);
      trades.addAll(page.trades);
    }

    final newest = trades.first.id;
    expect(trades.map((trade) => trade.id), [
      for (var id = newest; id >= 1; id--) id,
    ]);
    expect(trades.first.time.isAfter(trades.last.time), isTrue);
  });

  test('a page is the same whenever it is fetched', () async {
    final repository = SimulatedTradeRepository(succeed);
    final cursor = (await repository.fetchPage()).nextCursor;

    final once = await repository.fetchPage(after: cursor);
    final again = await repository.fetchPage(after: cursor);

    expect(again.trades, once.trades);
    expect(again.nextCursor, once.nextCursor);
  });

  test('the first page has new trades every time', () async {
    final repository = SimulatedTradeRepository(succeed);

    final before = (await repository.fetchPage()).trades;
    final after = (await repository.fetchPage()).trades;

    expect(after.first.id, greaterThan(before.first.id));
    expect(after, contains(before.first));
  });

  test('a failed request reaches the caller', () async {
    final repository = SimulatedTradeRepository(
      ({required isNextPage}) async => throw Failure.timeout,
    );

    await expectLater(repository.fetchPage(), throwsA(Failure.timeout));
  });
}
