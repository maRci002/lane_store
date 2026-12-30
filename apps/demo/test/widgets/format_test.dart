import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store_demo/widgets/format.dart';

void main() {
  test('money has two decimals and groups of three digits', () {
    expect([0, 5, 99, 100, 123456, 100000000].map(formatMoney), [
      r'$0.00',
      r'$0.05',
      r'$0.99',
      r'$1.00',
      r'$1,234.56',
      r'$1,000,000.00',
    ]);
  });

  test('a change is a percentage with a sign', () {
    expect([0.012, 0.0, -0.00345].map(formatChange), [
      '+1.20%',
      '+0.00%',
      '-0.34%',
    ]);
  });

  test('a time has two digits everywhere', () {
    expect(formatTime(DateTime(2026, 1, 5, 9, 5)), '09:05:00');
  });
}
