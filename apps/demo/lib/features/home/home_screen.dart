import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/data/simulated_server.dart';
import 'package:lane_store_demo/features/home/home_tab.dart';
import 'package:lane_store_demo/features/home/widgets/tab_content.dart';
import 'package:lane_store_demo/features/simulation/simulation_panel.dart';
import 'package:material_ui/material_ui.dart';

/// Shows one of the tabs, and the simulation panel next to it.
///
/// Nothing else needs the open tab, so a plain [State] is enough for it.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeTab _tab = HomeTab.portfolio;

  // Null until the user decides. Until then only a wide window shows the panel.
  bool? _showsSimulation;

  void _open(HomeTab tab) {
    if (tab == _tab) return;
    // A page that the server holds back is of no use to a closed screen.
    context.read<SimulatedServer>().releasePages();
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final Size(:width, :height) = MediaQuery.sizeOf(context);
    final isWide = width >= 840;
    final showsSimulation = _showsSimulation ?? isWide;
    return Scaffold(
      appBar: AppBar(
        title: Text(_tab.label),
        actions: [
          IconButton(
            tooltip: 'Simulation',
            isSelected: showsSimulation,
            icon: const Icon(Icons.tune),
            onPressed: () =>
                setState(() => _showsSimulation = !showsSimulation),
          ),
        ],
      ),
      // A phone that lies on its side has its camera and buttons at the sides.
      body: SafeArea(
        child: Flex(
          // A phone on its side is too low for two halves above each other.
          direction: isWide || width > height ? Axis.horizontal : Axis.vertical,
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: TabContent(_tab),
                ),
              ),
            ),
            if (showsSimulation)
              if (isWide)
                const SizedBox(width: 380, child: SimulationPanel())
              else
                const Expanded(child: SimulationPanel()),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab.index,
        onDestinationSelected: (index) => _open(HomeTab.values[index]),
        destinations: [
          for (final tab in HomeTab.values)
            NavigationDestination(icon: Icon(tab.icon), label: tab.label),
        ],
      ),
    );
  }
}
