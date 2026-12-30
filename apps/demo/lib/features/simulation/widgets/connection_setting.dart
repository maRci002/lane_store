import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/data/simulated_server.dart';
import 'package:lane_store_demo/data/simulated_server_state.dart';
import 'package:material_ui/material_ui.dart';

class ConnectionSetting extends StatelessWidget {
  const ConnectionSetting({super.key});

  @override
  Widget build(BuildContext context) => SwitchListTile(
    dense: true,
    visualDensity: VisualDensity.compact,
    title: const Text('Connect the price feed'),
    value: context.select((SimulatedServerState s) => s.isConnected),
    onChanged: (value) => context.read<SimulatedServer>().setConnected(value),
  );
}
