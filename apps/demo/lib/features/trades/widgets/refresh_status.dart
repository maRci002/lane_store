import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/features/trades/trades_state.dart';
import 'package:lane_store_demo/features/trades/widgets/retry_tile.dart';
import 'package:material_ui/material_ui.dart';

/// Shows above the list how loading the first page goes.
class RefreshStatus extends StatelessWidget {
  const RefreshStatus({super.key});

  @override
  Widget build(BuildContext context) =>
      switch (context.select((TradesState s) => (s.status, s.failure))) {
        (TradesStatus.loading, _) => const LinearProgressIndicator(),
        (TradesStatus.loadingError, final failure?) => RetryTile(failure),
        // As high as the progress indicator, so the list does not jump.
        _ => const SizedBox(height: 4),
      };
}
