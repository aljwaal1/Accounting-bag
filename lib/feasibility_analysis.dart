import 'dart:math' as math;

/// Annual, end-of-year cash flows. Initial investment is a negative cash flow at t=0.
class FeasibilityAnalysis {
  static double npv(double rate, List<double> cashFlows) {
    if (!rate.isFinite ||
        rate <= -1 ||
        cashFlows.isEmpty ||
        cashFlows.any((x) => !x.isFinite)) {
      throw ArgumentError('Invalid discount rate or cash flows');
    }
    var total = 0.0;
    for (var i = 0; i < cashFlows.length; i++) {
      total += cashFlows[i] / math.pow(1 + rate, i);
    }
    return total;
  }

  /// Finds a root using a bracketed bisection method; null if no bracket is found.
  /// Returns null for flows with multiple sign changes to avoid implying a unique IRR.
  static double? irr(List<double> flows) {
    if (flows.length < 2 ||
        flows.any((x) => !x.isFinite) ||
        !flows.any((x) => x < 0) ||
        !flows.any((x) => x > 0))
      return null;
    // Non-conventional cash flows can have multiple IRRs; avoid misleading single-root output.
    var signChanges = 0;
    var previousSign = 0;
    for (final value in flows) {
      final sign = value > 0 ? 1 : (value < 0 ? -1 : 0);
      if (sign == 0) continue;
      if (previousSign != 0 && previousSign != sign) signChanges++;
      previousSign = sign;
    }
    if (signChanges != 1) return null;
    final scale = flows.map((x) => x.abs()).reduce(math.max);
    final first = flows.indexWhere((x) => x != 0);
    final last = flows.lastIndexWhere((x) => x != 0);
    final normalized = flows
        .getRange(first, last + 1)
        .map((x) => x / scale)
        .toList(growable: false);
    bool sameSign(double a, double b) =>
        a != 0 && b != 0 && a.isNegative == b.isNegative;
    // Evaluate a polynomial with the same sign as NPV, multiplying
    // only by factors in [0, 1]. For negative rates, this is NPV times
    // (1+rate)^(last period); avoiding direct discounting prevents overflow.
    double signedValue(double rate) {
      final growth = 1 + rate;
      var value = 0.0;
      if (growth < 1) {
        for (final flow in normalized) {
          value = value * growth + flow;
        }
      } else {
        for (final flow in normalized.reversed) {
          value = value / growth + flow;
        }
      }
      return value;
    }

    var lo = -1 + 1.1102230246251565e-16; // closest double above -1
    var hi = 1.0;
    var left = signedValue(lo);
    var right = signedValue(hi);
    while (sameSign(left, right) && hi < 1000000) {
      hi = hi * 2 + 1;
      right = signedValue(hi);
    }
    if (left == 0) return lo;
    if (right == 0) return hi;
    if (sameSign(left, right)) return null;
    for (var i = 0; i < 180; i++) {
      final mid = (lo + hi) / 2;
      if (mid == lo || mid == hi) return mid;
      final value = signedValue(mid);
      if (value == 0) return mid;
      if (!sameSign(left, value)) {
        hi = mid;
      } else {
        lo = mid;
        left = value;
      }
    }
    return (lo + hi) / 2;
  }

  /// Interpolates recurring net cash flow within a year, but treats the
  /// separately identified terminal recovery as received only at year-end.
  static double? discountedPayback(
    double rate,
    List<double> flows, {
    double terminalRecovery = 0,
  }) {
    if (!terminalRecovery.isFinite ||
        terminalRecovery < 0 ||
        !rate.isFinite ||
        rate <= -1 ||
        flows.length < 2 ||
        flows.any((x) => !x.isFinite) ||
        flows.first >= 0)
      return null;
    var cumulative = flows.first;
    bool covers(double outstanding, double inflow) {
      // Allow only a few floating-point units at an exact break-even.
      return inflow >= outstanding ||
          (inflow.isFinite &&
              outstanding.isFinite &&
              outstanding - inflow <=
                  outstanding.abs() * 8.881784197001252e-16);
    }

    for (var i = 1; i < flows.length; i++) {
      final recovery = i == flows.length - 1 ? terminalRecovery : 0.0;
      final factor = math.pow(1 + rate, i);
      final discountedOperating = (flows[i] - recovery) / factor;
      if (discountedOperating > 0 && covers(-cumulative, discountedOperating)) {
        return (i - 1) + math.min(1.0, (-cumulative) / discountedOperating);
      }
      // Use the total final flow for this check, so the one-off receipt
      // cannot cause a fractional-year recovery.
      final discountedTotal = flows[i] / factor;
      if (recovery > 0 && covers(-cumulative, discountedTotal)) {
        return i.toDouble();
      }
      cumulative += discountedTotal;
    }
    return null;
  }

  static List<double> projection({
    required double investment,
    required double annualRevenue,
    required double annualOperatingCosts,
    required int years,
    required double revenueGrowth,
    required double costGrowth,
    double terminalRecovery = 0,
  }) {
    if (years < 1 ||
        years > 30 ||
        investment < 0 ||
        annualRevenue < 0 ||
        annualOperatingCosts < 0 ||
        terminalRecovery < 0 ||
        revenueGrowth <= -1 ||
        costGrowth <= -1 ||
        !investment.isFinite ||
        !annualRevenue.isFinite ||
        !annualOperatingCosts.isFinite ||
        !terminalRecovery.isFinite ||
        !revenueGrowth.isFinite ||
        !costGrowth.isFinite)
      throw ArgumentError('Invalid forecast inputs');
    final flows = <double>[-investment];
    for (var year = 1; year <= years; year++) {
      final income = annualRevenue * math.pow(1 + revenueGrowth, year - 1);
      final costs = annualOperatingCosts * math.pow(1 + costGrowth, year - 1);
      flows.add(income - costs + (year == years ? terminalRecovery : 0));
    }
    return flows;
  }
}
