import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store_demo/app.dart';

void main() {
  testWidgets('the app starts with the portfolio', (tester) async {
    await tester.pumpWidget(const TicklaneApp());

    expect(find.text('Total value'), findsOneWidget);
  });
}
