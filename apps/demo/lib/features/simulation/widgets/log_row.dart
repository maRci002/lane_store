import 'package:lane_store_demo/features/simulation/log_entry.dart';
import 'package:lane_store_demo/widgets/format.dart';
import 'package:material_ui/material_ui.dart';

class LogRow extends StatelessWidget {
  const LogRow(this.entry, {super.key});

  final LogEntry entry;

  @override
  Widget build(BuildContext context) {
    final LogEntry(:time, :lane, :operation, :event, :count) = entry;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Row(
        spacing: 8,
        children: [
          Text(formatTime(time)),
          Expanded(child: Text('$lane/$operation')),
          Text(count == 1 ? event.name : '${event.name} $count×'),
        ],
      ),
    );
  }
}
