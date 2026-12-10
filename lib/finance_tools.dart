import 'number_input.dart';

import 'package:flutter/material.dart';

import 'finance_math.dart';

export 'finance_math.dart' show FinanceMath;

class FinanceToolsScreen extends StatefulWidget {
  final bool en;
  const FinanceToolsScreen({super.key, required this.en});
  @override
  State<FinanceToolsScreen> createState() => _FinanceToolsState();
}

enum _FieldError {
  blank,
  invalidFormat,
  negative,
  notPositive,
  compounds,
  payments,
}

class _FinanceToolsState extends State<FinanceToolsScreen> {
  int mode = 0;
  bool monthlyNominal = false;
  double? total;
  double? basis;
  final fields = List.generate(4, (_) => TextEditingController());
  double? answer;
  final _focusNodes = List.generate(4, (_) => FocusNode());
  var _fieldErrors = <int, _FieldError>{};
  bool _resultOutOfRange = false;

  int? _maximumCount(int index) => switch ((mode, index)) {
    (1, 3) || (2, 1) => 365,
    (5, 2) || (6, 2) => 1200,
    _ => null,
  };

  _FieldError? _validateField(int index, String raw, double? number) {
    if (raw.trim().isEmpty) return _FieldError.blank;
    if (number == null) return _FieldError.invalidFormat;
    final maximum = _maximumCount(index);
    if (maximum != null) {
      if (number < 1 || number > maximum || number != number.roundToDouble()) {
        return maximum == 365 ? _FieldError.compounds : _FieldError.payments;
      }
      return null;
    }
    final positive = mode == 7 || (mode == 6 && index == 0);
    if (positive && number <= 0) return _FieldError.notPositive;
    if (number < 0) return _FieldError.negative;
    return null;
  }

  String? _errorText(int index) => switch (_fieldErrors[index]) {
    _FieldError.blank => t('أدخل قيمة لهذا الحقل.', 'Enter a value.'),
    _FieldError.invalidFormat => t(
      'أدخل رقمًا مثل ١٬٢٣٤٫٥٠.',
      'Enter a number such as 1,234.50.',
    ),
    _FieldError.negative => t(
      'أدخل صفرًا أو رقمًا موجبًا.',
      'Enter zero or a positive number.',
    ),
    _FieldError.notPositive => t(
      'أدخل رقمًا أكبر من صفر.',
      'Enter a number greater than zero.',
    ),
    _FieldError.compounds => t(
      'أدخل عددًا صحيحًا من ١ إلى ٣٦٥.',
      'Enter a whole number from 1 to 365.',
    ),
    _FieldError.payments => t(
      'أدخل عددًا صحيحًا من ١ إلى ١٢٠٠.',
      'Enter a whole number from 1 to 1,200.',
    ),
    null => null,
  };

  void _clearResult() {
    answer = total = basis = null;
    _resultOutOfRange = false;
  }

  void _focusFirstInvalid(int index) {
    // The form has at most four fields. Keeping them mounted means keyboard
    // recovery can reach even the first field from the bottom of the form.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_fieldErrors.containsKey(index)) return;
      final node = _focusNodes[index];
      final fieldContext = node.context;
      if (fieldContext == null) return;
      node.requestFocus();
      Scrollable.ensureVisible(fieldContext, alignment: .14);
    });
  }

  String t(String ar, String en) => widget.en ? en : ar;
  @override
  void dispose() {
    for (final c in fields) {
      c.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      t('الفائدة البسيطة', 'Simple interest'),
      t('الفائدة المركبة', 'Compound interest'),
      t('معدل الفائدة الفعلي', 'Effective annual rate'),
      t('القيمة الحالية', 'Present value'),
      t('القيمة المستقبلية', 'Future value'),
      t('القيمة المستقبلية للدفعات', 'Future value of annuity'),
      t('القسط الدوري للقرض', 'Loan installment'),
      t('معدل النمو المركب', 'CAGR'),
    ];
    final labels = [
      [
        t('أصل المبلغ', 'Principal'),
        t('الفائدة السنوية %', 'Annual rate %'),
        t('المدة بالسنوات', 'Years'),
      ],
      [
        t('أصل المبلغ', 'Principal'),
        t('الفائدة السنوية %', 'Annual rate %'),
        t('المدة بالسنوات', 'Years'),
        t('مرات التركيب سنويًا', 'Compounds per year'),
      ],
      [
        t('المعدل الاسمي السنوي %', 'Nominal annual rate %'),
        t('مرات التركيب سنويًا', 'Compounds per year'),
      ],
      [
        t('المبلغ المستقبلي', 'Future amount'),
        t('معدل الخصم السنوي %', 'Annual discount rate %'),
        t('المدة بالسنوات', 'Years'),
      ],
      [
        t('المبلغ الحالي', 'Present amount'),
        t('الفائدة السنوية %', 'Annual rate %'),
        t('المدة بالسنوات', 'Years'),
      ],
      [
        t('الدفعة الدورية', 'Payment per period'),
        monthlyNominal
            ? t('المعدل السنوي الاسمي %', 'Nominal annual rate %')
            : t('الفائدة لكل فترة %', 'Rate per period %'),
        t('عدد الدفعات', 'Number of payments'),
      ],
      [
        t('مبلغ القرض', 'Loan principal'),
        monthlyNominal
            ? t('المعدل السنوي الاسمي %', 'Nominal annual rate %')
            : t('الفائدة لكل فترة %', 'Rate per period %'),
        t('عدد الأقساط', 'Number of installments'),
      ],
      [
        t('القيمة الابتدائية', 'Starting value'),
        t('القيمة النهائية', 'Ending value'),
        t('المدة بالسنوات', 'Years'),
      ],
    ];
    final recurring = mode == 5 || mode == 6;
    const samples = [
      [10000, 8, 2],
      [10000, 8, 2, 12],
      [12, 12],
      [12100, 10, 2],
      [10000, 10, 2],
      [500, 1, 12],
      [12000, 1, 12],
      [10000, 12100, 2],
    ];
    void calculate() {
      final values = <double>[];
      final errors = <int, _FieldError>{};
      for (var i = 0; i < labels[mode].length; i++) {
        final raw = fields[i].text;
        final value = parseAccountingNumber(raw);
        final problem = _validateField(i, raw, value);
        if (problem != null) {
          errors[i] = problem;
        } else {
          values.add(value!);
        }
      }
      if (errors.isNotEmpty) {
        setState(() {
          _clearResult();
          _fieldErrors = errors;
        });
        _focusFirstInvalid(errors.keys.first);
        return;
      }

      final a = values[0],
          b = values[1],
          c = values.length > 2 ? values[2] : 0.0;
      final count = values.length > 3 ? values[3] : b;
      final rate = recurring && monthlyNominal ? b / 12 : b;
      final result = switch (mode) {
        0 => FinanceMath.simple(a, b, c),
        1 => FinanceMath.compound(a, b, c, count.toInt()),
        2 => FinanceMath.effectiveRate(a, count.toInt()),
        3 => FinanceMath.presentValue(a, b, c),
        4 => FinanceMath.futureValue(a, b, c),
        5 => FinanceMath.annuityFuture(a, rate, c.toInt()),
        6 => FinanceMath.loanPayment(a, rate, c.toInt()),
        7 => FinanceMath.cagr(a, b, c),
        _ => null,
      };
      setState(() {
        final accumulated = mode == 6 ? (result ?? 0) * c : result;
        final starting = mode == 5 ? a * c : a;
        final valid =
            result != null &&
            result.isFinite &&
            (!recurring || (accumulated!.isFinite && starting.isFinite));
        total = valid && recurring ? accumulated : null;
        basis = valid && recurring ? starting : null;
        answer = valid ? result : null;
        _fieldErrors = errors;
        _resultOutOfRange = !valid;
      });
    }

    final colors = Theme.of(context).colorScheme;
    return _scrollableForm(
      children: [
        Card(
          color: colors.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.calculate_outlined,
                  color: colors.onPrimaryContainer,
                ),
                const SizedBox(height: 6),
                Text(
                  t(
                    'الرياضيات المالية والفوائد',
                    'Financial mathematics & interest',
                  ),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  t(
                    'جرّب مثالًا ثم استبدل الأرقام بأرقامك.',
                    'Try an example, then enter your own figures.',
                  ),
                  style: TextStyle(color: colors.onPrimaryContainer),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          initialValue: mode,
          isExpanded: true,
          items: List.generate(
            titles.length,
            (i) => DropdownMenuItem(
              value: i,
              child: Text(titles[i], overflow: TextOverflow.ellipsis),
            ),
          ),
          onChanged: (v) => setState(() {
            mode = v ?? 0;
            monthlyNominal = false;
            _clearResult();
            _fieldErrors.clear();
            for (final f in fields) {
              f.clear();
            }
          }),
        ),
        const SizedBox(height: 12),
        if (recurring)
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            title: Text(
              t(
                'دفعات شهرية بمعدل سنوي اسمي',
                'Monthly payments with nominal annual rate',
              ),
            ),
            subtitle: Text(
              t(
                'المعدل الدوري = السنوي ÷ ١٢؛ أدخل عدد الأشهر.',
                'Periodic rate = annual rate ÷ 12; enter the number of months.',
              ),
            ),
            value: monthlyNominal,
            onChanged: (value) => setState(() {
              monthlyNominal = value;
              fields[1].clear();
              _clearResult();
              _fieldErrors.clear();
            }),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: const Icon(Icons.lightbulb_outline),
            label: Text(t('جرّب مثالًا عمليًا', 'Try a worked example')),
            onPressed: () {
              for (var i = 0; i < samples[mode].length; i++) {
                fields[i].text =
                    (i == 1 && recurring && monthlyNominal
                            ? samples[mode][i] * 12
                            : samples[mode][i])
                        .toString();
              }
              calculate();
            },
          ),
        ),
        for (var i = 0; i < labels[mode].length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              controller: fields[i],
              focusNode: _focusNodes[i],
              keyboardType: TextInputType.numberWithOptions(
                decimal: _maximumCount(i) == null,
              ),
              textDirection: TextDirection.ltr,
              textInputAction: i == labels[mode].length - 1
                  ? TextInputAction.done
                  : TextInputAction.next,
              onSubmitted: i == labels[mode].length - 1
                  ? (_) => calculate()
                  : null,
              onChanged: (_) {
                if (answer != null ||
                    _resultOutOfRange ||
                    _fieldErrors.containsKey(i)) {
                  setState(() {
                    _clearResult();
                    _fieldErrors.remove(i);
                  });
                }
              },
              decoration: InputDecoration(
                labelText: labels[mode][i],
                errorText: _errorText(i),
                errorMaxLines: 4,
                border: const OutlineInputBorder(),
              ),
            ),
          ),
        FilledButton(onPressed: calculate, child: Text(t('احسب', 'Calculate'))),
        if (answer != null || _resultOutOfRange)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Semantics(
              liveRegion: true,
              child: SelectableText(
                answer != null
                    ? '${t('النتيجة', 'Result')}: ${answer!.toStringAsFixed(2)}${mode == 2 || mode == 7 ? '%' : ''}'
                    : t(
                        'تعذّر عرض النتيجة بهذه القيم. راجع المبلغ أو المدة أو المعدّل.',
                        'These inputs produce an unsupported result. Check the amount, term or rate.',
                      ),
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: _resultOutOfRange ? colors.error : null),
              ),
            ),
          ),
        if (recurring && answer != null && total != null && basis != null)
          Card(
            color: colors.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mode == 6
                        ? '${t('إجمالي الأقساط', 'Total installments')}: ${total!.toStringAsFixed(2)}'
                        : '${t('مجموع الإيداعات', 'Total deposits')}: ${basis!.toStringAsFixed(2)}',
                  ),
                  Text(
                    '${t('الفائدة التقديرية', 'Estimated interest')}: ${(total! - basis!).clamp(0.0, double.infinity).toStringAsFixed(2)}',
                  ),
                ],
              ),
            ),
          ),
        if (recurring)
          Text(
            t(
              'دفعات متساوية في نهاية كل فترة، بمعدل ثابت، دون رسوم أو ضرائب. أُجري الحساب قبل تقريب الأقساط؛ ليس عرضًا مصرفيًا.',
              'Equal end-of-period payments at a constant rate. Excludes fees and taxes; calculated before rounding installments. Not a lender quote.',
            ),
          ),
        if (mode == 2)
          Text(
            t(
              'يعكس التركيب فقط، وليس تكلفة قرض تشمل الرسوم.',
              'Includes compounding only, not borrowing fees.',
            ),
          ),
        if (mode == 7)
          Text(
            t(
              'معدل نمو سنوي مكافئ دون إيداعات أو سحوبات خلال المدة.',
              'Equivalent annual growth without intervening deposits or withdrawals.',
            ),
          ),
      ],
    );
  }

  Widget _scrollableForm({required List<Widget> children}) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
