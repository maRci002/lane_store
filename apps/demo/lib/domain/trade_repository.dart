import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/domain/trade.dart';

/// A part of the trades, and where the next part starts. The last page has no
/// cursor.
typedef TradePage = ({List<Trade> trades, String? nextCursor});

/// Loads trades page by page, the newest first.
abstract interface class TradeRepository {
  /// Fetches the first page, or the one that starts at the cursor [after].
  ///
  /// Every expected problem is thrown as a [Failure], so the view models need
  /// not know where the trades come from.
  Future<TradePage> fetchPage({String? after});
}
