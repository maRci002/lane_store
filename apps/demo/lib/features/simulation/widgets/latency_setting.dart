import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/data/simulated_server.dart';
import 'package:lane_store_demo/data/simulated_server_state.dart';
import 'package:lane_store_demo/features/simulation/widgets/choice_setting.dart';
import 'package:material_ui/material_ui.dart';

class LatencySetting extends StatelessWidget {
  const LatencySetting({super.key});

  @override
  Widget build(BuildContext context) => ChoiceSetting(
    title: 'Latency',
    choices: const [
      (Duration(milliseconds: 500), '0.5 s'),
      (Duration(seconds: 1), '1 s'),
      (Duration(seconds: 3), '3 s'),
    ],
    selected: context.select((SimulatedServerState s) => s.latency),
    onSelected: (latency) =>
        context.read<SimulatedServer>().setLatency(latency),
  );
}
