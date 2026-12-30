import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/features/simulation/log_entry.dart';
import 'package:lane_store_demo/features/simulation/widgets/log_row.dart';
import 'package:material_ui/material_ui.dart';

class LogList extends StatelessWidget {
  const LogList({super.key});

  @override
  Widget build(BuildContext context) {
    final entries = context.select((List<LogEntry> entries) => entries);
    return SliverList.builder(
      itemCount: entries.length,
      itemBuilder: (_, index) => LogRow(entries[index]),
    );
  }
}
