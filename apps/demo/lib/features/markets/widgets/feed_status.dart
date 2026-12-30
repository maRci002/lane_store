import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/features/markets/markets_state.dart';
import 'package:lane_store_demo/widgets/failure_text.dart';
import 'package:material_ui/material_ui.dart';

/// Tells whether the prices are live.
class FeedStatus extends StatelessWidget {
  const FeedStatus({super.key});

  @override
  Widget build(BuildContext context) {
    final (failure, hasQuotes) = context.select(
      (MarketsState s) => (s.failure, s.quotes.isNotEmpty),
    );
    return failure != null
        ? ListTile(
            leading: const Icon(Icons.cloud_off),
            title: FailureText(failure),
            subtitle: hasQuotes
                ? const Text('These are the last known prices.')
                : null,
          )
        : ListTile(
            leading: const Icon(Icons.sensors),
            title: Text(hasQuotes ? 'Live' : 'Connecting…'),
            subtitle: const Text('The prices are made up.'),
          );
  }
}
