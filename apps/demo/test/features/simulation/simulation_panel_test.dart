import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store/lane_store.dart';
import 'package:lane_store_demo/data/simulated_server.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/features/simulation/activity_log.dart';
import 'package:lane_store_demo/features/simulation/simulation_panel.dart';
import 'package:lane_store_demo/features/simulation/widgets/log_row.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late SimulatedServer server;
  late ActivityLog log;

  Future<void> pumpPanel(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: ViewModelScope(
        create: () => server = SimulatedServer(),
        source: (server) => server.state,
        close: (server) => server.close(),
        child: ViewModelScope(
          create: () => log = ActivityLog(),
          source: (log) => log.entries,
          close: (log) => log.close(),
          child: const SimulationPanel(),
        ),
      ),
    ),
  );

  testWidgets('the settings are grouped by the screen they belong to', (
    tester,
  ) async {
    await pumpPanel(tester);
    final markets = tester.getCenter(find.text('Markets')).dy;

    double y(String text) => tester.getCenter(find.text(text)).dy;
    expect(y('Trades'), lessThan(y('Latency')));
    for (final setting in ['Latency', 'Requests', 'Hold the next page']) {
      expect(y(setting), lessThan(markets));
    }
    expect(y('Connect the price feed'), greaterThan(markets));
  });

  testWidgets('the settings change the server', (tester) async {
    await pumpPanel(tester);

    await tester.tap(find.text('3 s'));
    await tester.tap(find.text('Offline'));
    await tester.tap(find.text('Hold the next page'));
    await tester.tap(find.text('Connect the price feed'));
    await tester.pump();

    final state = server.state.value;
    expect(state.latency, const Duration(seconds: 3));
    expect(state.failure, Failure.offline);
    expect((state.holdsPages, state.isConnected), (true, false));

    await tester.tap(find.text('OK'));
    expect(server.state.value.failure, isNull);
  });

  testWidgets('the log shows what the lanes did, until it is cleared', (
    tester,
  ) async {
    await pumpPanel(tester);

    log
      ..record('pages', 'loadMore', LaneEvent.dropped)
      ..record('pages', 'loadMore', LaneEvent.dropped)
      ..record('prices', 'watch', LaneEvent.started);
    await tester.pump();
    await tester.pump();
    expect(find.text('pages/loadMore'), findsOneWidget);
    expect(find.text('dropped 2×'), findsOneWidget);
    expect(find.text('started'), findsOneWidget);

    await tester.tap(find.text('Clear'));
    await tester.pump();
    expect(find.byType(LogRow), findsNothing);
  });
}
