double? parseAccountingNumber(String input) {
  var s=input.trim().replaceAll('٬',',').replaceAll('٫','.').replaceAll('−','-');
  s=s.split('').map((ch){
    final a='٠١٢٣٤٥٦٧٨٩'.indexOf(ch), b='۰۱۲۳۴۵۶۷۸۹'.indexOf(ch);
    return a>=0?a.toString():b>=0?b.toString():ch;
  }).join();
  if(s.contains(',')&&!RegExp(r'^[+-]?\d{1,3}(,\d{3})+(\.\d+)?$').hasMatch(s))return null;
  final value=double.tryParse(s.replaceAll(',',''));
  if (value == null || !value.isFinite) return null;
  // A nonzero significand that underflows must not be treated as a real zero.
  if (value == 0 && RegExp(r'[1-9]').hasMatch(s.split(RegExp('[eE]')).first)) {
    return null;
  }
  return value;
}
