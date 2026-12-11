import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_bag/feasibility_analysis.dart';

void main() {
  test('IRR is invariant to units and tiny cash flows', () {
    expect(FeasibilityAnalysis.irr([-1e-22, 1.1e-22]), closeTo(0.1, 1e-10));
    expect(FeasibilityAnalysis.irr([-1e300, 1.1e300]), closeTo(0.1, 1e-10));
  });
  test('NPV for initial outlay and two annual inflows', () {
    expect(
      FeasibilityAnalysis.npv(0.10, [-100, 60, 60]),
      closeTo(4.1322314, 0.0001),
    );
  });
  test('IRR for simple one-year project', () {
    expect(FeasibilityAnalysis.irr([-100, 110]), closeTo(0.10, 0.000001));
  });
  test('IRR unavailable without a sign change', () {
    expect(FeasibilityAnalysis.irr([100, 110]), isNull);
  });
  test('zero growth projection and terminal recovery', () {
    expect(
      FeasibilityAnalysis.projection(
        investment: 100,
        annualRevenue: 80,
        annualOperatingCosts: 30,
        years: 2,
        revenueGrowth: 0,
        costGrowth: 0,
        terminalRecovery: 10,
      ),
      [-100, 50, 60],
    );
  });
  test('discounted payback within second year', () {
    expect(
      FeasibilityAnalysis.discountedPayback(0, [-100, 60, 60]),
      closeTo(1.6666667, 0.00001),
    );
  });
  test('IRR brackets deep losses without expanding below -100 percent', () {
    // -100000 + 1/(1+r) = 0, so 1+r = 0.00001.
    expect(FeasibilityAnalysis.irr([-100000, 1]), closeTo(-0.99999, 1e-13));
    // (1+r)^30 = 1e-30, so 1+r = 0.1. Direct discounting
    // near -100 percent overflows, even though the root is ordinary.
    expect(
      FeasibilityAnalysis.irr([-1, ...List<double>.filled(29, 0), 1e-30]),
      closeTo(-0.9, 1e-13),
    );
  });

  test('multiple sign changes still suppress a single IRR', () {
    expect(FeasibilityAnalysis.irr([-100, 230, -132]), isNull);
  });

  test('payback does not distribute terminal recovery through the year', () {
    expect(
      FeasibilityAnalysis.discountedPayback(0, [
        -100,
        120,
      ], terminalRecovery: 120),
      1,
    );
    expect(
      FeasibilityAnalysis.discountedPayback(.10, [
        -100,
        55,
        121,
      ], terminalRecovery: 121),
      2,
    );
    expect(
      FeasibilityAnalysis.discountedPayback(0, [
        -100,
        60,
        160,
      ], terminalRecovery: 100),
      closeTo(1 + 40 / 60, 1e-12),
    );
    expect(
      FeasibilityAnalysis.discountedPayback(.10, [
        -100,
        110,
      ], terminalRecovery: 110),
      1,
    );
    expect(
      FeasibilityAnalysis.discountedPayback(0, [
        -100,
        20,
      ], terminalRecovery: 90),
      isNull,
    );
  });

  test('reject invalid discount rate', () {
    expect(() => FeasibilityAnalysis.npv(-1, [-100, 110]), throwsArgumentError);
  });
}
