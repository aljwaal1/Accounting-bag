import 'project_store.dart';
import 'number_input.dart';
import 'feasibility_analysis.dart';
import 'package:flutter/material.dart';

enum FeasibilityKind {
  revenue,
  operatingFixed,
  operatingVariable,
  startup,
  investment
}

enum FeasibilityFrequency { once, monthly, yearly }

class FeasibilityItem {
  final String category;
  final String description;
  final FeasibilityKind kind;
  final FeasibilityFrequency frequency;
  final double quantity;
  final double unitPrice;
  const FeasibilityItem(
      {required this.category,
      required this.description,
      required this.kind,
      required this.frequency,
      required this.quantity,
      required this.unitPrice});
  double get total => quantity * unitPrice;
  double get annual =>
      total * (frequency == FeasibilityFrequency.monthly ? 12 : 1);
}

class FeasibilityModel {
  static double annualRevenue(Iterable<FeasibilityItem> items) => items
      .where((e) => e.kind == FeasibilityKind.revenue)
      .fold(0, (s, e) => s + e.annual);
  static double annualOperatingCosts(Iterable<FeasibilityItem> items) => items
      .where((e) =>
          e.kind == FeasibilityKind.operatingFixed ||
          e.kind == FeasibilityKind.operatingVariable)
      .fold(0, (s, e) => s + e.annual);
  static double initialOutlay(Iterable<FeasibilityItem> items) => items
      .where((e) =>
          e.kind == FeasibilityKind.startup ||
          e.kind == FeasibilityKind.investment)
      .fold(0, (s, e) => s + e.total);
  static double operatingSurplus(Iterable<FeasibilityItem> items) =>
      annualRevenue(items) - annualOperatingCosts(items);
  static double? simplePayback(Iterable<FeasibilityItem> items) {
    final surplus = operatingSurplus(items);
    return surplus > 0 ? initialOutlay(items) / surplus : null;
  }
}

class FeasibilityScreen extends StatefulWidget {
  final bool en;
  const FeasibilityScreen({super.key, required this.en});
  @override
  State<FeasibilityScreen> createState() => _FeasibilityState();
}

class _FeasibilityState extends State<FeasibilityScreen> {
  final items = <FeasibilityItem>[];
  final category = TextEditingController(),
      description = TextEditingController(),
      quantity = TextEditingController(text: '1'),
      price = TextEditingController();
  FeasibilityKind kind = FeasibilityKind.operatingFixed;
  FeasibilityFrequency frequency = FeasibilityFrequency.monthly;
  int? editing;
  final discountRate = TextEditingController(text: '10');
  final growthRate = TextEditingController(text: '0');
  final costGrowthRate = TextEditingController(text: '0');
  final years = TextEditingController(text: '5');
  final recovery = TextEditingController(text: '0');
  bool showProjection = false;
  String? error;
  bool projectBusy = false;
  String t(String ar, String en) => widget.en ? en : ar;
  String kindName(FeasibilityKind k) => switch (k) {
        FeasibilityKind.revenue => t('إيرادات', 'Revenue'),
        FeasibilityKind.operatingFixed =>
          t('مصروف تشغيلي ثابت', 'Fixed operating expense'),
        FeasibilityKind.operatingVariable =>
          t('مصروف تشغيلي متغير', 'Variable operating expense'),
        FeasibilityKind.startup => t('مصروف تأسيسي', 'Startup expense'),
        FeasibilityKind.investment => t('استثمار أولي', 'Capital investment')
      };
  String frequencyName(FeasibilityFrequency f) => switch (f) {
        FeasibilityFrequency.once => t('مرة واحدة', 'One-time'),
        FeasibilityFrequency.monthly => t('شهري', 'Monthly'),
        FeasibilityFrequency.yearly => t('سنوي', 'Yearly')
      };
  @override
  void dispose() {
    category.dispose();
    description.dispose();
    quantity.dispose();
    price.dispose();
    discountRate.dispose();
    growthRate.dispose();
    costGrowthRate.dispose();
    years.dispose();
    recovery.dispose();
    projectName.dispose();
    super.dispose();
  }

  void reset() {
    category.clear();
    description.clear();
    quantity.text = '1';
    price.clear();
    kind = FeasibilityKind.operatingFixed;
    frequency = FeasibilityFrequency.monthly;
    editing = null;
    error = null;
  }

  void save() {
    final q = parseAccountingNumber(quantity.text.trim());
    final p = parseAccountingNumber(price.text.trim());
    if (category.text.trim().isEmpty ||
        description.text.trim().isEmpty ||
        q == null ||
        p == null ||
        !q.isFinite ||
        !p.isFinite ||
        q <= 0 ||
        p < 0 ||
        !(q * p).isFinite ||
        !(q * p * (frequency == FeasibilityFrequency.monthly ? 12 : 1))
            .isFinite ||
        ((kind == FeasibilityKind.startup ||
                kind == FeasibilityKind.investment) &&
            frequency != FeasibilityFrequency.once) ||
        ((kind == FeasibilityKind.revenue ||
                kind == FeasibilityKind.operatingFixed ||
                kind == FeasibilityKind.operatingVariable) &&
            frequency == FeasibilityFrequency.once)) {
      setState(() => error = t(
          'أدخل تصنيفًا ووصفًا وقيمًا صالحة، وتأكد من دورية البند',
          'Enter a category, description, valid amounts and matching frequency'));
      return;
    }
    final item = FeasibilityItem(
        category: category.text.trim(),
        description: description.text.trim(),
        kind: kind,
        frequency: frequency,
        quantity: q,
        unitPrice: p);
    setState(() {
      if (editing == null) {
        items.add(item);
      } else {
        items[editing!] = item;
      }
      showProjection = false;
      reset();
    });
  }

  void edit(int i) {
    final x = items[i];
    setState(() {
      editing = i;
      category.text = x.category;
      description.text = x.description;
      quantity.text = x.quantity.toString();
      price.text = x.unitPrice.toString();
      kind = x.kind;
      frequency = x.frequency;
      showProjection = false;
      error = null;
    });
  }

  final projectName = TextEditingController();
  Future<void> saveProject() async {
    if (projectBusy) return;
    final name = projectName.text.trim();
    if (name.isEmpty) {
      setState(() => error = t(
          'اكتب اسم المشروع قبل الحفظ', 'Enter a project name before saving'));
      return;
    }
    final data = <String, dynamic>{
      'items': items
          .map((x) => {
                'category': x.category,
                'description': x.description,
                'kind': x.kind.name,
                'frequency': x.frequency.name,
                'quantity': x.quantity,
                'unitPrice': x.unitPrice
              })
          .toList(),
      'discount': discountRate.text,
      'growth': growthRate.text,
      'costGrowth': costGrowthRate.text,
      'years': years.text,
      'recovery': recovery.text,
    };
    setState(() {
      projectBusy = true;
      error = null;
    });
    try {
      if (!await ProjectStore.save(name, data)) {
        if (!mounted) return;
        final overwrite = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
                  title: Text(
                      t('استبدال المشروع المحفوظ؟', 'Replace saved project?')),
                  content: Text(name),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(t('إلغاء', 'Cancel'))),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(t('استبدل', 'Replace'))),
                  ],
                ));
        if (overwrite != true || !mounted) return;
        await ProjectStore.save(name, data, overwrite: true);
      }
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t('تم حفظ المشروع', 'Project saved'))));
    } catch (_) {
      if (mounted)
        setState(() => error = t('تعذر حفظ المشروع على الجهاز',
            'Unable to save the project on this device'));
    } finally {
      if (mounted) setState(() => projectBusy = false);
    }
  }

  Future<void> openProject() async {
    if (projectBusy) return;
    setState(() {
      projectBusy = true;
      error = null;
    });
    try {
      final names = await ProjectStore.names();
      if (!mounted) return;
      final name = await showDialog<String>(
          context: context,
          builder: (ctx) => SimpleDialog(
                  title: Text(t('فتح مشروع محفوظ (استبدال البيانات الحالية)',
                      'Open saved project (replace current data)')),
                  children: [
                    if (names.isEmpty)
                      Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                              t('لا توجد مشاريع محفوظة', 'No saved projects'))),
                    for (final n in names)
                      SimpleDialogOption(
                          onPressed: () => Navigator.pop(ctx, n),
                          child: Text(n)),
                    SimpleDialogOption(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(t('إلغاء', 'Cancel'))),
                  ]));
      if (name == null || !mounted) return;
      final data = await ProjectStore.load(name);
      if (!mounted) return;
      if (data == null) throw const FormatException('Saved project missing');
      final restored = (data['items'] as List)
          .map((x) => FeasibilityItem(
              category: x['category'] as String,
              description: x['description'] as String,
              kind: FeasibilityKind.values.byName(x['kind'] as String),
              frequency:
                  FeasibilityFrequency.values.byName(x['frequency'] as String),
              quantity: (x['quantity'] as num).toDouble(),
              unitPrice: (x['unitPrice'] as num).toDouble()))
          .toList();
      final discount = (data['discount'] as String?) ?? '10';
      final growth = (data['growth'] as String?) ?? '0';
      final costGrowth = (data['costGrowth'] as String?) ?? '0';
      final horizon = (data['years'] as String?) ?? '5';
      final terminal = (data['recovery'] as String?) ?? '0';
      if (restored.any((item) =>
          item.quantity <= 0 || item.unitPrice < 0 || !item.annual.isFinite)) {
        throw const FormatException('Invalid project item totals');
      }
      // Read the whole record first; a failed load never discards the draft.
      setState(() {
        items
          ..clear()
          ..addAll(restored);
        reset();
        projectName.text = name;
        discountRate.text = discount;
        growthRate.text = growth;
        costGrowthRate.text = costGrowth;
        years.text = horizon;
        recovery.text = terminal;
        showProjection = false;
      });
    } catch (_) {
      if (mounted)
        setState(() => error = t(
            'تعذر فتح المشروع. بقيت بياناتك الحالية كما هي.',
            'Unable to open the project. Your current data was kept.'));
    } finally {
      if (mounted) setState(() => projectBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final revenue = FeasibilityModel.annualRevenue(items),
        costs = FeasibilityModel.annualOperatingCosts(items),
        initial = FeasibilityModel.initialOutlay(items),
        surplus = FeasibilityModel.operatingSurplus(items);
    final payback = FeasibilityModel.simplePayback(items);
    return ListView(padding: const EdgeInsets.all(12), children: [
      Text(
          t('دراسة جدوى مشروع — البنود المرنة',
              'Project feasibility — flexible line items'),
          style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      Text(t(
          'أضف أي تصنيف وبند إيراد أو مصروف أو استثمار. هذا تقدير تشغيلي أولي، وليس دراسة جدوى نهائية.',
          'Add custom revenue, expense or investment categories. This is an initial operating estimate, not a complete feasibility study.')),
      const SizedBox(height: 12),
      TextField(
          controller: projectName,
          decoration:
              InputDecoration(labelText: t('اسم المشروع', 'Project name'))),
      Wrap(spacing: 8, children: [
        OutlinedButton(
            onPressed: projectBusy ? null : saveProject,
            child: Text(t('حفظ أو تحديث المشروع بالاسم',
                'Save or update project by name'))),
        OutlinedButton(
            onPressed: projectBusy ? null : openProject,
            child: Text(t('فتح مشروع', 'Open project'))),
      ]),
      TextField(
          controller: category,
          decoration: InputDecoration(
              labelText: t('اسم التصنيف المخصص', 'Custom category'),
              border: const OutlineInputBorder())),
      const SizedBox(height: 8),
      TextField(
          controller: description,
          decoration: InputDecoration(
              labelText: t('وصف البند', 'Line item description'),
              border: const OutlineInputBorder())),
      const SizedBox(height: 8),
      DropdownButtonFormField<FeasibilityKind>(
          key: ValueKey('kind-${kind.name}'),
          initialValue: kind,
          isExpanded: true,
          decoration: InputDecoration(
              labelText: t('طبيعة البند', 'Item type'),
              border: const OutlineInputBorder()),
          items: FeasibilityKind.values
              .map((k) => DropdownMenuItem(value: k, child: Text(kindName(k))))
              .toList(),
          onChanged: (v) => setState(() {
                showProjection = false;
                kind = v ?? kind;
                frequency = (kind == FeasibilityKind.startup ||
                        kind == FeasibilityKind.investment)
                    ? FeasibilityFrequency.once
                    : FeasibilityFrequency.monthly;
              })),
      const SizedBox(height: 8),
      DropdownButtonFormField<FeasibilityFrequency>(
          key: ValueKey('${kind.name}-${frequency.name}'),
          initialValue: frequency,
          isExpanded: true,
          decoration: InputDecoration(
              labelText: t('التكرار', 'Frequency'),
              border: const OutlineInputBorder()),
          items: (kind == FeasibilityKind.startup ||
                      kind == FeasibilityKind.investment
                  ? [FeasibilityFrequency.once]
                  : [FeasibilityFrequency.monthly, FeasibilityFrequency.yearly])
              .map((f) =>
                  DropdownMenuItem(value: f, child: Text(frequencyName(f))))
              .toList(),
          onChanged: (v) => setState(() {
                showProjection = false;
                frequency = v ?? frequency;
              })),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
            child: TextField(
                controller: quantity,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                    labelText: t('الكمية', 'Quantity'),
                    border: const OutlineInputBorder()))),
        const SizedBox(width: 8),
        Expanded(
            child: TextField(
                controller: price,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                    labelText: t('سعر الوحدة', 'Unit price'),
                    border: const OutlineInputBorder()))),
      ]),
      if (error != null)
        Padding(
            padding: const EdgeInsets.all(8),
            child: Text(error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error))),
      const SizedBox(height: 10),
      FilledButton.icon(
          onPressed: save,
          icon: Icon(editing == null ? Icons.add : Icons.save),
          label: Text(editing == null
              ? t('إضافة البند', 'Add item')
              : t('حفظ التعديل', 'Save changes'))),
      if (editing != null)
        TextButton(
            onPressed: () => setState(reset),
            child: Text(t('إلغاء التعديل', 'Cancel editing'))),
      const Divider(),
      for (var i = 0; i < items.length; i++)
        Card(
            child: ListTile(
                title: Text('${items[i].category} — ${items[i].description}'),
                subtitle: Text(
                    '${kindName(items[i].kind)} • ${frequencyName(items[i].frequency)} • ${items[i].total.toStringAsFixed(2)}'),
                trailing: Wrap(spacing: 0, children: [
                  IconButton(
                      tooltip: t('تعديل', 'Edit'),
                      onPressed: () => edit(i),
                      icon: const Icon(Icons.edit_outlined)),
                  IconButton(
                      tooltip: t('حذف', 'Delete'),
                      onPressed: () => setState(() {
                            items.removeAt(i);
                            showProjection = false;
                            reset();
                          }),
                      icon: const Icon(Icons.delete_outline)),
                ]))),
      const Divider(),
      for (final entry in [
        (t('الإيرادات السنوية', 'Annual revenue'), revenue),
        (t('المصروفات التشغيلية السنوية', 'Annual operating costs'), costs),
        (
          t('الاستثمار والمصاريف التأسيسية',
              'Initial investment and startup costs'),
          initial
        ),
        (
          t('الفائض التشغيلي قبل الإهلاك والتمويل والضرائب',
              'Operating surplus before depreciation, finance and tax'),
          surplus
        )
      ])
        ListTile(
            title: Text(entry.$1), trailing: Text(entry.$2.toStringAsFixed(2))),
      ListTile(
          title: Text(
              t('الاسترداد البسيط التقريبي', 'Approximate simple payback')),
          subtitle: Text(payback == null
              ? t('غير متاح دون فائض تشغيلي موجب',
                  'Unavailable without positive operating surplus')
              : '${payback.toStringAsFixed(2)} ${t('سنة', 'years')}')),
      const Divider(),
      Text(
          t('التوقعات المالية متعددة السنوات', 'Multi-year financial forecast'),
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      for (final pair in [
        (years, t('عدد سنوات الدراسة (1–30)', 'Forecast years (1–30)')),
        (discountRate, t('معدل الخصم السنوي %', 'Annual discount rate %')),
        (growthRate, t('نمو الإيرادات السنوي %', 'Annual revenue growth %')),
        (costGrowthRate, t('نمو التكاليف السنوي %', 'Annual cost growth %')),
        (
          recovery,
          t('القيمة المستردة في نهاية المشروع', 'Terminal recovery value')
        )
      ])
        Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextField(
                controller: pair.$1,
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true, signed: true),
                onChanged: (_) => setState(() => showProjection = false),
                decoration: InputDecoration(
                    labelText: pair.$2, border: const OutlineInputBorder()))),
      FilledButton(
          onPressed: () => setState(() => showProjection = true),
          child: Text(t(
              'تحليل التدفقات والجدوى', 'Analyze cash flows and feasibility'))),
      if (showProjection)
        Builder(builder: (context) {
          final horizon = parseAccountingNumber(years.text);
          final n = horizon != null &&
                  horizon >= 1 &&
                  horizon <= 30 &&
                  horizon == horizon.truncateToDouble()
              ? horizon.toInt()
              : null;
          final rate = parseAccountingNumber(discountRate.text.trim());
          final rg = parseAccountingNumber(growthRate.text.trim());
          final cg = parseAccountingNumber(costGrowthRate.text.trim());
          final terminal = parseAccountingNumber(recovery.text.trim());
          if (n == null ||
              n < 1 ||
              n > 30 ||
              rate == null ||
              rg == null ||
              cg == null ||
              terminal == null ||
              !rate.isFinite ||
              !rg.isFinite ||
              !cg.isFinite ||
              !terminal.isFinite ||
              rate <= -100 ||
              rg <= -100 ||
              cg <= -100 ||
              terminal < 0) {
            return Padding(
                padding: const EdgeInsets.all(12),
                child: Text(t(
                    'تحقق من سنوات الدراسة والمعدلات والقيمة المستردة',
                    'Check forecast years, rates and terminal value')));
          }
          Widget amountError() => Padding(
              padding: const EdgeInsets.all(12),
              child: Text(t(
                  'القيم كبيرة جدًا لهذا التحليل. راجع المبالغ والمعدلات.',
                  'Values are too large for this analysis. Review the amounts and rates.')));
          if (![initial, revenue, costs].every((amount) => amount.isFinite)) {
            return amountError();
          }
          final flows = FeasibilityAnalysis.projection(
              investment: initial,
              annualRevenue: revenue,
              annualOperatingCosts: costs,
              years: n,
              revenueGrowth: rg / 100,
              costGrowth: cg / 100,
              terminalRecovery: terminal);
          if (flows.any((flow) => !flow.isFinite)) return amountError();
          final npv = FeasibilityAnalysis.npv(rate / 100, flows);
          if (!npv.isFinite) return amountError();
          final irr = FeasibilityAnalysis.irr(flows);
          final discounted =
              FeasibilityAnalysis.discountedPayback(rate / 100, flows);
          final colors = Theme.of(context).colorScheme;
              final positive = npv > 0;
              final unfavorable = npv < 0;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    color: unfavorable
                        ? colors.errorContainer
                        : colors.tertiaryContainer,
                    child: ListTile(
                      leading: Icon(
                        unfavorable
                            ? Icons.trending_down
                            : positive
                            ? Icons.trending_up
                            : Icons.trending_flat,
                        color: unfavorable
                            ? colors.onErrorContainer
                            : colors.onTertiaryContainer,
                      ),
                      textColor: unfavorable
                          ? colors.onErrorContainer
                          : colors.onTertiaryContainer,
                      title: Text(
                        t(
                          'صافي القيمة الحالية (NPV)',
                          'Net present value (NPV)',
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SelectableText(npv.toStringAsFixed(2)),
                          Text(
                            unfavorable
                                ? t(
                                    'أقل من العائد المستهدف وفق مدخلاتك.',
                                    'Below the target return under your assumptions.',
                                  )
                                : positive
                                ? t(
                                    'يتجاوز العائد المستهدف وفق مدخلاتك.',
                                    'Above the target return under your assumptions.',
                                  )
                                : t(
                                    'يعادل العائد المستهدف وفق مدخلاتك.',
                                    'Matches the target return under your assumptions.',
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ListTile(
                    title: Text(
                      t(
                        'معدل العائد الداخلي (IRR)',
                        'Internal rate of return (IRR)',
                      ),
                    ),
                    subtitle: Text(
                      irr == null
                          ? t(
                              'لا يمكن عرض معدل عائد داخلي وحيد موثوق لهذه التدفقات.',
                              'A reliable single IRR cannot be shown for these cash flows.',
                            )
                          : '${(irr * 100).toStringAsFixed(2)}%',
                    ),
                  ),
                  ListTile(
                    title: Text(t('الاسترداد المخصوم', 'Discounted payback')),
                    subtitle: Text(discounted == null
                        ? t('لا يُسترد خلال مدة الدراسة',
                            'Not recovered during forecast')
                        : '${discounted.toStringAsFixed(2)} ${t('سنة', 'years')}')),
                Text(t(
                    'التدفقات النقدية السنوية (السنة صفر = الاستثمار الأولي)',
                    'Annual cash flows (year zero = initial outlay)')),
                for (var i = 0; i < flows.length; i++)
                  ListTile(
                      dense: true,
                      title: Text('${t('السنة', 'Year')} $i'),
                      trailing: Text(flows[i].toStringAsFixed(2))),
                Text(t(
                    'النتائج افتراضية مبسطة قبل التمويل والضرائب ورأس المال العامل؛ لا تصلح وحدها لاتخاذ قرار استثماري.',
                    'Simplified unlevered, pre-tax projection excluding working capital; not sufficient alone for an investment decision.'))
              ]);
        }),
      Text(t(
          'تنبيه: تتضمن التوقعات خصم التدفقات السنوية، لكنها لا تشمل الضرائب أو رأس المال العامل أو التمويل أو التدفقات داخل السنة. احفظ المشروع بالاسم للرجوع إليه لاحقًا.',
          'Note: annual flows are discounted, but tax, working capital, financing and intra-year cash timing are excluded. Save the project by name to reopen it later.'))
    ]);
  }
}
