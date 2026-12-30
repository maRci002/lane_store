import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/features/simulation/activity_log.dart';
import 'package:material_ui/material_ui.dart';

class LogHeader extends StatelessWidget {
  const LogHeader({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    visualDensity: VisualDensity.compact,
    title: const Text('Activity log'),
    trailing: TextButton(
      onPressed: () => context.read<ActivityLog>().clear(),
      child: const Text('Clear'),
    ),
  );
}
