import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/data/sample_holdings.dart';
import 'package:lane_store_demo/data/simulated_server.dart';
import 'package:lane_store_demo/features/home/home_screen.dart';
import 'package:lane_store_demo/features/portfolio/portfolio_view_model.dart';
import 'package:lane_store_demo/features/simulation/activity_log.dart';
import 'package:material_ui/material_ui.dart';

/// The root of the app. What it creates lives as long as the app, and not only
/// as long as a tab is open.
class TicklaneApp extends StatelessWidget {
  const TicklaneApp({super.key});

  @override
  Widget build(BuildContext context) => ViewModelScope(
    create: SimulatedServer.new,
    source: (server) => server.state,
    close: (server) => server.close(),
    child: ViewModelScope(
      create: ActivityLog.new,
      source: (log) => log.entries,
      close: (log) => log.close(),
      child: ViewModelScope(
        create: () => PortfolioViewModel(sampleHoldings),
        source: (vm) => vm.state,
        close: (vm) => vm.close(),
        child: MaterialApp(
          title: 'Ticklane',
          debugShowCheckedModeBanner: false,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          home: const HomeScreen(),
        ),
      ),
    ),
  );

  static ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF00658A),
      brightness: brightness,
    ),
  );
}
