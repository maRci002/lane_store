import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/features/trades/trades_view_model.dart';
import 'package:material_ui/material_ui.dart';

/// Does the same as pulling the list down, which a mouse cannot do.
class RefreshButton extends StatelessWidget {
  const RefreshButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Refresh',
    icon: const Icon(Icons.refresh),
    onPressed: () => context.read<TradesViewModel>().refresh(),
  );
}
