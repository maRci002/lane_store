import 'dart:async';

import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/features/trades/trades_state.dart';
import 'package:lane_store_demo/features/trades/trades_view_model.dart';
import 'package:lane_store_demo/features/trades/widgets/retry_tile.dart';
import 'package:material_ui/material_ui.dart';

/// Shows below the list how loading the next page goes.
///
/// It also starts loading when it is created, which happens as soon as the end
/// of the list is near the screen.
class NextPageStatus extends StatefulWidget {
  const NextPageStatus({super.key});

  @override
  State<NextPageStatus> createState() => _NextPageStatusState();
}

class _NextPageStatusState extends State<NextPageStatus> {
  @override
  void initState() {
    super.initState();
    unawaited(context.read<TradesViewModel>().loadMore());
  }

  @override
  Widget build(BuildContext context) {
    final (status, failure, isLastPage) = context.select(
      (TradesState s) => (s.status, s.failure, s.nextCursor == null),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 72),
      child: Center(
        child: switch ((status, failure)) {
          (TradesStatus.paginating, _) => const CircularProgressIndicator(),
          (TradesStatus.paginatingError, final failure?) => RetryTile(failure),
          (TradesStatus.loaded, _) when isLastPage => const Text(
            'There are no more trades.',
          ),
          _ => null,
        },
      ),
    );
  }
}
