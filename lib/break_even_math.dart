/// Minimum number of whole units needed to cover fixed costs.
///
/// Decimal inputs are aligned before subtraction and ceiling division. A
/// binary floating-point artifact such as 1.15 - 1.05 must not add a unit.
int? minimumBreakEvenUnits(double fixed, double price, double variable) {
  if (![fixed, price, variable].every((x) => x.isFinite && x >= 0) ||
      price <= variable) {
    return null;
  }
  final parts = [fixed, price, variable].map(_decimalParts).toList();
  final minimumExponent = parts
      .map((x) => x.$2)
      .reduce((a, b) => a < b ? a : b);
  final ten = BigInt.from(10);
  final scaled = parts
      .map((part) => part.$1 * ten.pow(part.$2 - minimumExponent))
      .toList();
  final margin = scaled[1] - scaled[2];
  final units = (scaled[0] + margin - BigInt.one) ~/ margin;
  // Avoid an integer result that the result formatter cannot represent exactly.
  return units > BigInt.from(9007199254740991) ? null : units.toInt();
}

(BigInt, int) _decimalParts(double value) {
  final components = value.toString().toLowerCase().split('e');
  final mantissa = components.first.split('.');
  final fraction = mantissa.length == 2 ? mantissa[1] : '';
  final exponent = components.length == 2 ? int.parse(components[1]) : 0;
  return (BigInt.parse(mantissa.first + fraction), exponent - fraction.length);
}
