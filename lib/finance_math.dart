import 'dart:math' as math;

/// Rates are percentages (8 is 8%). Annuity and loan rates are per period.
abstract final class FinanceMath {
  static double simple(double principal, double rate, double years) =>
      principal * (1 + rate / 100 * years);

  static double compound(
    double principal,
    double rate,
    double years,
    int periods,
  ) => principal * math.exp((years * periods) * _log1p(rate / 100 / periods));

  static double effectiveRate(double nominal, int periods) =>
      _expm1(periods * _log1p(nominal / 100 / periods)) * 100;

  static double presentValue(double future, double rate, double years) =>
      future * math.exp(-years * _log1p(rate / 100));

  static double futureValue(double present, double rate, double years) =>
      present * math.exp(years * _log1p(rate / 100));

  static double annuityFuture(double payment, double rate, int periods) {
    final r = rate / 100;
    if (r == 0) return payment * periods;
    return payment * (_expm1(periods * _log1p(r)) / r);
  }

  static double loanPayment(double principal, double rate, int periods) {
    final r = rate / 100;
    if (r == 0) return principal / periods;
    return principal * (r / -_expm1(-periods * _log1p(r)));
  }

  static double cagr(double start, double end, double years) {
    final relativeChange = (end - start) / start;
    final growthLog = relativeChange.abs() < 0.01
        ? _log1p(relativeChange)
        : math.log(end) - math.log(start);
    return _expm1(growthLog / years) * 100;
  }

  // Avoid rounding 1+x to 1 and losing significant digits near zero.
  static double _log1p(double x) => x.abs() < 0.0001
      ? x * (1 + x * (-0.5 + x * (1 / 3 + x * (-0.25 + x / 5))))
      : math.log(1 + x);

  static double _expm1(double x) => x.abs() < 0.0001
      ? x * (1 + x * (0.5 + x * (1 / 6 + x * (1 / 24 + x / 120))))
      : math.exp(x) - 1;
}
