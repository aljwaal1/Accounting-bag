import 'package:accounting_bag/finance_tools.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'monthly nominal loan example states rate and separates interest',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: FinanceToolsScreen(en: true))),
      );
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Loan installment').last);
      await tester.pumpAndSettle();
      final toggle = find.byType(SwitchListTile);
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      final example = find.text('Try a worked example');
      await tester.ensureVisible(example);
      await tester.tap(example);
      await tester.pumpAndSettle();
      final annualRate = find.widgetWithText(
        TextField,
        'Nominal annual rate %',
      );
      expect(tester.widget<TextField>(annualRate).controller!.text, '12');
      await tester.scrollUntilVisible(
        find.text('Result: 1066.19'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Result: 1066.19'), findsOneWidget);
      expect(find.text('Total installments: 12794.23'), findsOneWidget);
      expect(find.text('Estimated interest: 794.23'), findsOneWidget);
      await tester.scrollUntilVisible(
        annualRate,
        -160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(annualRate, '6');
      await tester.pumpAndSettle();
      expect(find.text('Result: 1066.19'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
