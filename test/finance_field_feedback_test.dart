import 'package:accounting_bag/finance_tools.dart';
import 'package:accounting_bag/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Finder field(String label) => find.descendant(
  of: find.byType(FinanceToolsScreen),
  matching: find.byWidgetPredicate(
    (widget) => widget is TextField && widget.decoration?.labelText == label,
  ),
);

void main() {
  testWidgets(
    'Arabic finance errors identify both fields, keep valid values and focus the first at phone width',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const AccountingBag());
      await tester.pumpAndSettle();
      final financeTab = find.text('الفوائد والتمويل');
      await tester.ensureVisible(financeTab);
      await tester.tap(financeTab);
      await tester.pumpAndSettle();

      final screen = find.byType(FinanceToolsScreen);
      final menu = find.descendant(
        of: screen,
        matching: find.byType(DropdownButtonFormField<int>),
      );
      expect(screen, findsOneWidget);
      final scroller = find
          .descendant(of: screen, matching: find.byType(Scrollable))
          .first;
      Future<void> reveal(Finder target) async {
        await tester.dragUntilVisible(
          target.hitTestable(),
          scroller,
          const Offset(0, -90),
        );
        await tester.pumpAndSettle();
      }

      await reveal(menu);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('الفائدة المركبة').last);
      await tester.pumpAndSettle();

      Future<void> enter(String label, String value) async {
        await reveal(field(label));
        await tester.enterText(field(label), value);
        await tester.pump();
      }

      final principal = field('أصل المبلغ');
      final annual = field('الفائدة السنوية %');
      final compounds = field('مرات التركيب سنويًا');
      await enter('أصل المبلغ', '١٬٠');
      await enter('الفائدة السنوية %', '٨');
      await enter('المدة بالسنوات', '٢');
      await enter('مرات التركيب سنويًا', '١٢٫٥');

      final calc = find.descendant(
        of: screen,
        matching: find.widgetWithText(FilledButton, 'احسب'),
      );
      Future<void> submit() async {
        await reveal(calc);
        await tester.tap(calc);
        await tester.pumpAndSettle();
      }

      tester.view.viewInsets = const FakeViewPadding(bottom: 245);
      await tester.pumpAndSettle();
      await submit();
      expect(principal.hitTestable(), findsOneWidget);
      final principalInput = tester.widget<TextField>(principal);
      expect(principalInput.decoration!.errorText, 'أدخل رقمًا مثل ١٬٢٣٤٫٥٠.');
      final compoundInput = tester.widget<TextField>(compounds);
      expect(
        compoundInput.decoration!.errorText,
        'أدخل عددًا صحيحًا من ١ إلى ٣٦٥.',
      );
      expect(principalInput.focusNode!.hasFocus, isTrue);
      expect(
        compoundInput.keyboardType,
        const TextInputType.numberWithOptions(),
      );
      expect(tester.widget<TextField>(annual).controller!.text, '٨');
      expect(tester.takeException(), isNull);

      await tester.enterText(principal, '١٠٬٠٠٠');
      await tester.pump();
      expect(tester.widget<TextField>(principal).decoration!.errorText, isNull);
      expect(
        tester.widget<TextField>(compounds).decoration!.errorText,
        isNotNull,
      );
      await enter('مرات التركيب سنويًا', '١٢');
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await submit();
      expect(find.text('النتيجة: 11728.88'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
