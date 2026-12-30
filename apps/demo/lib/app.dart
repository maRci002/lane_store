import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/data/sample_holdings.dart';
import 'package:lane_store_demo/features/portfolio/portfolio_screen.dart';
import 'package:lane_store_demo/features/portfolio/portfolio_view_model.dart';
import 'package:material_ui/material_ui.dart';

/// The root of the app. What it creates lives as long as the app.
class TicklaneApp extends StatelessWidget {
  const TicklaneApp({super.key});

  @override
  Widget build(BuildContext context) => ViewModelScope(
    create: () => PortfolioViewModel(sampleHoldings),
    source: (vm) => vm.state,
    close: (vm) => vm.close(),
    child: MaterialApp(
      title: 'Ticklane',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: Scaffold(
        appBar: AppBar(title: const Text('Portfolio')),
        body: const PortfolioScreen(),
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
