import 'dart:async';

import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store/lane_store.dart';
import 'package:lane_store_demo/domain/trade_repository.dart';
import 'package:lane_store_demo/features/trades/trades_view_model.dart';
import 'package:lane_store_demo/features/trades/widgets/refresh_button.dart';
import 'package:lane_store_demo/features/trades/widgets/refresh_status.dart';
import 'package:lane_store_demo/features/trades/widgets/trade_count.dart';
import 'package:lane_store_demo/features/trades/widgets/trade_list.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the trades of the market, and loads older ones while scrolling.
class TradesScreen extends StatelessWidget {
  const TradesScreen({required this.repository, this.observer, super.key});

  final TradeRepository repository;
  final LaneObserver? observer;

  @override
  Widget build(BuildContext context) => ViewModelScope(
    create: () {
      final viewModel = TradesViewModel(repository, observer: observer);
      unawaited(viewModel.refresh());
      return viewModel;
    },
    source: (vm) => vm.state,
    close: (vm) => vm.close(),
    child: const Column(
      children: [
        ListTile(
          title: Text('Latest trades'),
          subtitle: TradeCount(),
          trailing: RefreshButton(),
        ),
        RefreshStatus(),
        Expanded(child: TradeList()),
      ],
    ),
  );
}
