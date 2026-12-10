import 'package:accounting_bag/feasibility.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Finder input(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

Widget screen() =>
    const MaterialApp(home: Scaffold(body: FeasibilityScreen(en: true)));

Future<void> enter(WidgetTester tester, String label, String value) async {
  final field = input(label);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pump();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'restores named work, forecast inputs and an incomplete line separately',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      await enter(tester, 'Project name', 'Library project');
      await enter(tester, 'Custom category', 'Rent');
      await enter(tester, 'Line item description', 'Office');
      await enter(tester, 'Unit price', '75');
      final add = find.widgetWithText(FilledButton, 'Add item');
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pump();
      expect(find.text('Rent — Office'), findsOneWidget);
      await enter(tester, 'Custom category', 'Pending supplies');
      await enter(tester, 'Forecast years (1–30)', '7');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(input('Project name')).controller!.text,
        'Library project',
      );
      expect(
        tester.widget<TextField>(input('Custom category')).controller!.text,
        'Pending supplies',
      );
      expect(find.text('Rent — Office'), findsOneWidget);
      final years = input('Forecast years (1–30)');
      await tester.ensureVisible(years);
      expect(tester.widget<TextField>(years).controller!.text, '7');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'named project save flags the unfinished item before enumerating stored data',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      await enter(tester, 'Project name', 'Test project');
      await enter(tester, 'Custom category', 'Travel');
      await tester.tap(
        find.widgetWithText(OutlinedButton, 'Save or update project by name'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Add or cancel the unfinished item before saving the project.',
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(input('Custom category')).controller!.text,
        'Travel',
      );
    },
  );
}
