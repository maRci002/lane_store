import 'dart:async';

import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store/lane_store.dart';
import 'package:lane_store_demo/domain/market_feed.dart';
import 'package:lane_store_demo/features/markets/markets_view_model.dart';
import 'package:lane_store_demo/features/markets/widgets/feed_status.dart';
import 'package:lane_store_demo/features/markets/widgets/quote_list.dart';
import 'package:material_ui/material_ui.dart';

/// Shows live prices for as long as it is open.
class MarketsScreen extends StatelessWidget {
  const MarketsScreen({required this.feed, this.observer, super.key});

  final MarketFeed feed;
  final LaneObserver? observer;

  @override
  Widget build(BuildContext context) => ViewModelScope(
    create: () {
      final viewModel = MarketsViewModel(feed, observer: observer);
      unawaited(viewModel.watchPrices());
      return viewModel;
    },
    source: (vm) => vm.state,
    close: (vm) => vm.close(),
    child: const Column(
      children: [
        FeedStatus(),
        Expanded(child: QuoteList()),
      ],
    ),
  );
}
