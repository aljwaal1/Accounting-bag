import 'package:accounting_bag/break_even_math.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('whole-unit ceiling is exact at a decimal boundary', () {
    expect(minimumBreakEvenUnits(1, 1.15, 1.05), 10);
    expect(minimumBreakEvenUnits(1.01, 1.15, 1.05), 11);
    expect(minimumBreakEvenUnits(0.000000001, 0.000000002, 0.000000001), 1);
  });

  test('negative inputs and nonpositive contributions are undefined', () {
    expect(minimumBreakEvenUnits(0, 20, 10), 0);
    expect(minimumBreakEvenUnits(1000, 20, 10), 100);
    expect(minimumBreakEvenUnits(0, 10, 10), isNull);
    expect(minimumBreakEvenUnits(1, 10, 11), isNull);
    expect(minimumBreakEvenUnits(-1, 20, 10), isNull);
    expect(minimumBreakEvenUnits(double.infinity, 20, 10), isNull);
    expect(minimumBreakEvenUnits(1e25, 1.15, 1.05), isNull);
  });
}
