import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store_demo/main.dart';

void main() {
  testWidgets('the app starts and shows the home screen', (tester) async {
    await tester.pumpWidget(const TicklaneApp());

    expect(find.text('Ticklane'), findsOneWidget);
  });
}
