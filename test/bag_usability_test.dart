import 'package:accounting_bag/comprehensive_ratios.dart';
import 'package:accounting_bag/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
      'keeps calculator inputs and translates its result on language switch',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const AccountingBag());
    await tester.pumpAndSettle();
    final screen = find.byType(CalculatorScreen);
    final fields =
        find.descendant(of: screen, matching: find.byType(TextField));
    for (final (i, text) in [(0, '١٠٬٠٠٠'), (1, '١٬٠٠٠'), (2, '٣')]) {
      await tester.enterText(fields.at(i), text);
    }
    final calculate = find.widgetWithText(FilledButton, 'احسب');
    await tester.ensureVisible(calculate);
    await tester.pumpAndSettle();
    await tester.tap(calculate);
    await tester.pump();
    expect(find.textContaining('3,000.00'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(fields.first).controller!.text, '١٠٬٠٠٠');
    expect(find.text('Result: 3,000.00'), findsOneWidget);
    await tester.enterText(fields.first, '12000');
    await tester.pump();
    expect(find.text('Result: 3,000.00'), findsNothing);
  });

  testWidgets('section search explains no matches and can be reset',
      (tester) async {
    await tester.pumpWidget(const AccountingBag());
    final search = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == 'ابحث عن قسم');
    await tester.enterText(search, 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('ما في أقسام مطابقة'), findsOneWidget);
    await tester.tap(find.byTooltip('مسح البحث'));
    await tester.pumpAndSettle();
    expect(find.text('الحاسبات'), findsOneWidget);
  });

  testWidgets('keyboard leaves room for a calculator on a compact phone',
      (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(const AccountingBag());
    await tester.pumpAndSettle();
    final screen = find.byType(CalculatorScreen);
    final field =
        find.descendant(of: screen, matching: find.byType(TextField)).first;
    await tester.enterText(field, '٤٥');
    tester.view.viewInsets = const FakeViewPadding(bottom: 250);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('الحاسبات'), findsNothing);
    expect(tester.widget<TextField>(field).controller!.text, '٤٥');
  });

  testWidgets(
      'does not silently interpret a malformed balance or derive over it',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
      body: ComprehensiveRatiosScreen(en: true),
    )));
    for (final (label, value) in [
      ('Total liabilities', '60'),
      ('Ending total assets', '1,5'),
      ('Ending equity', '40'),
    ]) {
      final field = find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == label);
      await tester.scrollUntilVisible(field, 175,
          scrollable: find.byType(Scrollable).first);
      await tester.enterText(field, value);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    final calculate = find.widgetWithText(FilledButton, 'Calculate all ratios');
    expect(tester.widget<FilledButton>(calculate).onPressed, isNull);
    await tester.scrollUntilVisible(
        find.text('• Invalid value for: Ending total assets'), 220,
        scrollable: find.byType(Scrollable).first);
    expect(
        find.text('• Invalid value for: Ending total assets'), findsOneWidget);
    expect(find.text('Ending total assets: 100.00 (auto-calculated)'),
        findsNothing);
  });
}
