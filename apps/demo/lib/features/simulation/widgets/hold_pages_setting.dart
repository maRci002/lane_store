import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/data/simulated_server.dart';
import 'package:lane_store_demo/data/simulated_server_state.dart';
import 'package:material_ui/material_ui.dart';

class HoldPagesSetting extends StatelessWidget {
  const HoldPagesSetting({super.key});

  @override
  Widget build(BuildContext context) {
    final (holdsPages, heldPages) = context.select(
      (SimulatedServerState s) => (s.holdsPages, s.heldPages),
    );
    return SwitchListTile(
      dense: true,
      visualDensity: VisualDensity.compact,
      title: const Text('Hold the next page'),
      subtitle: Text(
        heldPages == 0
            ? 'Then scroll the list to the end, and refresh.'
            : 'Waiting: $heldPages. Turn this off to let it arrive.',
      ),
      value: holdsPages,
      onChanged: (value) =>
          context.read<SimulatedServer>().setHoldsPages(value),
    );
  }
}
