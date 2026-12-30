import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/data/simulated_server.dart';
import 'package:lane_store_demo/data/simulated_server_state.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/features/simulation/widgets/choice_setting.dart';
import 'package:material_ui/material_ui.dart';

class FailureSetting extends StatelessWidget {
  const FailureSetting({super.key});

  @override
  Widget build(BuildContext context) => ChoiceSetting(
    title: 'Requests',
    choices: const [
      (null, 'OK'),
      (Failure.offline, 'Offline'),
      (Failure.timeout, 'Timeout'),
      (Failure.unexpected, 'Error'),
    ],
    selected: context.select((SimulatedServerState s) => s.failure),
    onSelected: (failure) =>
        context.read<SimulatedServer>().setFailure(failure),
  );
}
