import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/features/trades/trades_view_model.dart';
import 'package:lane_store_demo/widgets/failure_text.dart';
import 'package:material_ui/material_ui.dart';

/// Tells what went wrong, and offers to try it again.
class RetryTile extends StatelessWidget {
  const RetryTile(this.failure, {super.key});

  final Failure failure;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.error_outline),
    title: FailureText(failure),
    trailing: TextButton(
      onPressed: () => context.read<TradesViewModel>().retry(),
      child: const Text('Retry'),
    ),
  );
}
