import 'package:lane_store_demo/features/simulation/widgets/connection_setting.dart';
import 'package:lane_store_demo/features/simulation/widgets/failure_setting.dart';
import 'package:lane_store_demo/features/simulation/widgets/hold_pages_setting.dart';
import 'package:lane_store_demo/features/simulation/widgets/latency_setting.dart';
import 'package:lane_store_demo/features/simulation/widgets/log_header.dart';
import 'package:lane_store_demo/features/simulation/widgets/log_list.dart';
import 'package:lane_store_demo/features/simulation/widgets/setting_group_title.dart';
import 'package:material_ui/material_ui.dart';

/// Makes the simulated server slow, faulty or unreachable, and shows what the
/// lanes do about it.
class SimulationPanel extends StatelessWidget {
  const SimulationPanel({super.key});

  @override
  Widget build(BuildContext context) => Material(
    color: ColorScheme.of(context).surfaceContainer,
    child: CustomScrollView(
      primary: false, // The screen next to it has the primary controller.
      slivers: [
        SliverList.list(
          children: const [
            SettingGroupTitle('Trades'),
            LatencySetting(),
            FailureSetting(),
            HoldPagesSetting(),
            SettingGroupTitle('Markets'),
            ConnectionSetting(),
            LogHeader(),
          ],
        ),
        const LogList(),
      ],
    ),
  );
}
