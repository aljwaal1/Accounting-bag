import 'package:accounting_bag/finance_tools.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tiny nonzero rates approach the zero-rate payment limits', () {
    const ratePercent = 0.000000000000001;
    final annuity = FinanceMath.annuityFuture(125, ratePercent, 24);
    final loan = FinanceMath.loanPayment(12500, ratePercent, 24);
    final annualRate = FinanceMath.effectiveRate(ratePercent, 12);
    expect(annuity, closeTo(3000, 1e-9));
    expect(loan, closeTo(12500 / 24, 1e-9));
    expect(annualRate, closeTo(ratePercent, 1e-27));
  });

  test('ordinary loan and annuity examples keep their payment conventions', () {
    expect(FinanceMath.annuityFuture(100, 1, 12), closeTo(1268.2503, .0001));
    expect(FinanceMath.loanPayment(1000, 1, 12), closeTo(88.84879, .0001));
    expect(FinanceMath.effectiveRate(12, 12), closeTo(12.682503, .0001));
  });
}
