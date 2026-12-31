import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/models/harvest_calculation.dart';
import 'package:rainwater_calculator/providers/calculations_controller.dart';
import 'package:rainwater_calculator/screens/calculator_screen.dart';
import 'package:rainwater_calculator/services/local_storage_service.dart';
import 'package:rainwater_calculator/services/rainwater_calculator_service.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';
import 'package:rainwater_calculator/utils/unit_converter.dart';
import 'package:rainwater_calculator/utils/validators.dart';

void main() {
  test('AppValidators checks required text, numbers, and optional fields', () {
    expect(
      AppValidators.requiredText('', fieldName: 'a name'),
      'Enter a name',
    );
    expect(AppValidators.requiredText('Main roof', fieldName: 'a name'), isNull);
    expect(
      AppValidators.positiveNumber('-5', fieldName: 'area'),
      'Enter a valid positive number',
    );
    expect(
      AppValidators.positiveNumber('250', fieldName: 'area', maxValue: 100),
      'area exceeds supported range',
    );
    expect(
      AppValidators.optionalPositiveInt('', fieldName: 'Household size'),
      isNull,
    );
    expect(
      AppValidators.optionalPositiveInt('abc', fieldName: 'Household size'),
      'Enter a valid whole number',
    );
    expect(
      AppValidators.optionalPositiveInt('4', fieldName: 'Household size'),
      isNull,
    );
  });

  test('RainwaterCalculatorService and UnitConverter compute accurately', () {
    final yieldNoFlush = RainwaterCalculatorService.estimateHarvestableLiters(
      roofAreaSqMeters: 100,
      rainfallMm: 100,
      roofType: RoofType.metal,
      applyFirstFlush: false,
    );
    expect(yieldNoFlush, closeTo(9000, 0.001));
    expect(RainwaterCalculatorService.recommendTankLiters(yieldNoFlush), 10000);

    final yieldWithFlush = RainwaterCalculatorService.estimateHarvestableLiters(
      roofAreaSqMeters: 100,
      rainfallMm: 100,
      roofType: RoofType.metal,
      applyFirstFlush: true,
    );
    expect(yieldWithFlush, closeTo(8820, 0.001));

    expect(
      UnitConverter.sqFeetToSqMeters(UnitConverter.sqMetersToSqFeet(100)),
      closeTo(100, 0.001),
    );
    expect(
      UnitConverter.inchesToMm(UnitConverter.mmToInches(120)),
      closeTo(120, 0.001),
    );
  });

  testWidgets('CalculatorScreen validates empty submit and saves valid estimate',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final controller = CalculationsController(storage: storage);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CalculatorScreen(calculationsController: controller),
      ),
    );

    // Invalid empty submit displays inline validation errors and saves nothing.
    final saveButton = find.text('Save estimate');
    await tester.scrollUntilVisible(
      saveButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(controller.isEmpty, isTrue);

    await tester.scrollUntilVisible(
      find.text('Enter an estimate name'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Enter an estimate name'), findsOneWidget);
    expect(find.text('Enter roof area'), findsOneWidget);
    expect(find.text('Enter rainfall depth'), findsOneWidget);

    // Fill valid metric values
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Estimate name'),
      'East wing roof',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Roof area (m²)'),
      '100',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Rainfall depth (mm)'),
      '100',
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Estimated potential'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Estimated potential'), findsOneWidget);
    expect(find.text('8820 L'), findsOneWidget);

    await tester.scrollUntilVisible(
      saveButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    // Persisted locally into SharedPreferences
    final reloaded = CalculationsController(storage: storage);
    await reloaded.load();
    expect(reloaded.calculations.length, 1);
    expect(reloaded.calculations.single.label, 'East wing roof');
    expect(reloaded.calculations.single.harvestableLiters, closeTo(8820, 0.01));
  });

  testWidgets('CalculatorScreen converts Imperial inputs into canonical metric',
      (tester) async {
    final controller = CalculationsController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CalculatorScreen(
          calculationsController: controller,
          unitSystem: UnitSystem.imperial,
        ),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Estimate name'),
      'Imperial test roof',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Roof area (ft²)'),
      '1076.391',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Rainfall depth (in)'),
      '4',
    );
    await tester.pumpAndSettle();

    final saveButton = find.text('Save estimate');
    await tester.scrollUntilVisible(
      saveButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(controller.calculations.length, 1);
    final saved = controller.calculations.single;
    expect(saved.roofAreaSqMeters, closeTo(100, 0.1));
    expect(saved.rainfallMm, closeTo(101.6, 0.1));
  });
}
