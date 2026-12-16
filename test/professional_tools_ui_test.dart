import 'package:accounting_bag/professional_tools.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('an already selected tool preserves inputs and lists the result', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: ProfessionalTools(en: true)),
    ));
    await tester.tap(find.text('Break-even'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '1');
    await tester.enterText(fields.at(1), '1.15');
    await tester.enterText(fields.at(2), '1.05');
    await tester.tap(find.text('Break-even'));
    await tester.pumpAndSettle();
    expect(find.text('1.15'), findsOneWidget);
    final result = find.text('Minimum whole units to break even: 10');
    await tester.ensureVisible(result);
    expect(result, findsOneWidget);
    expect(find.text('Calculation results'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
