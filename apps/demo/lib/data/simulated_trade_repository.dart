import 'dart:math';

import 'package:lane_store_demo/data/instruments.dart';
import 'package:lane_store_demo/domain/trade.dart';
import 'package:lane_store_demo/domain/trade_repository.dart';

/// Generates the trades instead of storing them.
///
/// Every trade follows from its id, so a page is the same whenever it is
/// fetched.
final class SimulatedTradeRepository implements TradeRepository {
  /// The given function is awaited before every answer. It takes as long as a
  /// request, and may throw like one.
  SimulatedTradeRepository(this._request);

  static const _pageSize = 20;

  final Future<void> Function({required bool isNextPage}) _request;

  int _newestId = 500;

  @override
  Future<TradePage> fetchPage({String? after}) async {
    await _request(isNextPage: after != null);
    // The market has moved on since the last time.
    if (after == null) _newestId += 3;
    final first = after == null ? _newestId : int.parse(after) - 1;
    final last = max(first - _pageSize + 1, 1);
    return (
      trades: [for (var id = first; id >= last; id--) _trade(id)],
      nextCursor: last == 1 ? null : '$last',
    );
  }

  static Trade _trade(int id) {
    final random = Random(id);
    final (instrument, close) =
        previousCloses[random.nextInt(previousCloses.length)];
    return Trade(
      id: id,
      symbol: instrument.symbol,
      side: random.nextBool() ? TradeSide.buy : TradeSide.sell,
      quantity: 1 + random.nextInt(100),
      // Within 2% of the previous close.
      price: (close * (0.98 + 0.04 * random.nextDouble())).round(),
      time: DateTime.utc(2026, 1, 5, 9, 30).add(Duration(seconds: 13 * id)),
    );
  }
}
