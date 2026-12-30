import 'dart:async';

import 'package:lane_store_demo/domain/trade.dart';
import 'package:lane_store_demo/domain/trade_repository.dart';

typedef FakeRequest = ({String? after, Completer<TradePage> reply});

/// Answers a request only when the test completes its reply.
final class FakeTradeRepository implements TradeRepository {
  final List<FakeRequest> requests = [];

  @override
  Future<TradePage> fetchPage({String? after}) {
    final request = (after: after, reply: Completer<TradePage>());
    requests.add(request);
    return request.reply.future;
  }
}

/// A page of trades with the ids from [first] down to [last].
TradePage pageOf(int first, int last, {bool isLastPage = false}) => (
  trades: [
    for (var id = first; id >= last; id--)
      Trade(
        id: id,
        symbol: 'AAPL',
        side: TradeSide.buy,
        quantity: 1,
        price: 100,
        time: DateTime(2026),
      ),
  ],
  nextCursor: isLastPage ? null : '$last',
);
