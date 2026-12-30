import 'package:lane_store_demo/features/home/home_tab.dart';
import 'package:lane_store_demo/features/home/widgets/tab_content.dart';
import 'package:material_ui/material_ui.dart';

/// Shows one of the tabs.
///
/// Nothing else needs the open tab, so a plain [State] is enough for it.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeTab _tab = HomeTab.portfolio;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_tab.label)),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: TabContent(_tab),
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab.index,
      onDestinationSelected: (index) =>
          setState(() => _tab = HomeTab.values[index]),
      destinations: [
        for (final tab in HomeTab.values)
          NavigationDestination(icon: Icon(tab.icon), label: tab.label),
      ],
    ),
  );
}
