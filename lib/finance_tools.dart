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

class _FinanceToolsState extends State<FinanceToolsScreen> {
  int mode = 0;
  bool monthlyNominal = false;
  double? total;
  double? basis;
  final fields = List.generate(4, (_) => TextEditingController());
  double? answer;
  int? error;
  String t(String ar, String en) => widget.en ? en : ar;
  @override
  void dispose() {
    for (final c in fields) {
      c.dispose();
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
      for (var i = 0; i < labels[mode].length; i++) {
        final value = parseAccountingNumber(fields[i].text.trim());
        if (value == null || !value.isFinite) {
          setState(() {
            answer = null;
            error = 1;
          });
          return;
        }
        values.add(value);
      }
      final a = values[0],
          b = values[1],
          c = values.length > 2 ? values[2] : 0.0;
      double? result;
      final count = values.length > 3 ? values[3] : b;
      final validCount =
          count > 0 && count == count.roundToDouble() && count <= 365;
      final validPeriods = c > 0 && c == c.roundToDouble() && c <= 1200;
      final rate = recurring && monthlyNominal ? b / 12 : b;
      switch (mode) {
        case 0:
          if (a >= 0 && b >= 0 && c >= 0) result = FinanceMath.simple(a, b, c);
          break;
        case 1:
          if (a >= 0 && b >= 0 && c >= 0 && validCount)
            result = FinanceMath.compound(a, b, c, count.toInt());
          break;
        case 2:
          if (a >= 0 && validCount)
            result = FinanceMath.effectiveRate(a, count.toInt());
          break;
        case 3:
          if (a >= 0 && b >= 0 && c >= 0)
            result = FinanceMath.presentValue(a, b, c);
          break;
        case 4:
          if (a >= 0 && b >= 0 && c >= 0)
            result = FinanceMath.futureValue(a, b, c);
          break;
        case 5:
          if (a >= 0 && b >= 0 && validPeriods)
            result = FinanceMath.annuityFuture(a, rate, c.toInt());
          break;
        case 6:
          if (a > 0 && b >= 0 && validPeriods)
            result = FinanceMath.loanPayment(a, rate, c.toInt());
          break;
        case 7:
          if (a > 0 && b > 0 && c > 0) result = FinanceMath.cagr(a, b, c);
          break;
      }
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
        error = valid ? null : 2;
      });
    }

    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(12),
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
            answer = null;
            error = null;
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
              answer = null;
              error = null;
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
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textDirection: TextDirection.ltr,
              textInputAction: i == labels[mode].length - 1
                  ? TextInputAction.done
                  : TextInputAction.next,
              onSubmitted: i == labels[mode].length - 1
                  ? (_) => calculate()
                  : null,
              onChanged: (_) {
                if (answer != null || error != null)
                  setState(() {
                    answer = null;
                    error = null;
                  });
              },
              decoration: InputDecoration(
                labelText: labels[mode][i],
                border: const OutlineInputBorder(),
              ),
            ),
          ),
        FilledButton(onPressed: calculate, child: Text(t('احسب', 'Calculate'))),
        if (answer != null || error != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Semantics(
              liveRegion: true,
              child: SelectableText(
                answer != null
                    ? '${t('النتيجة', 'Result')}: ${answer!.toStringAsFixed(2)}${mode == 2 || mode == 7 ? '%' : ''}'
                    : error == 1
                    ? t(
                        'أدخل أرقامًا صحيحة لجميع الحقول',
                        'Enter valid numbers in all fields',
                      )
                    : t(
                        'تحقق من القيم والمدة والمعدلات',
                        'Check values, terms and rates',
                      ),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: error == null
                      ? null
                      : Theme.of(context).colorScheme.error,
                ),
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
}
