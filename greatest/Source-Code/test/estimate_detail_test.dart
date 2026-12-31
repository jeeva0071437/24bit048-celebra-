import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/models/harvest_calculation.dart';
import 'package:rainwater_calculator/providers/calculations_controller.dart';
import 'package:rainwater_calculator/screens/estimate_detail_screen.dart';
import 'package:rainwater_calculator/services/local_storage_service.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('HarvestCalculation JSON round-trips notes, reminders, and milestones',
      () {
    final original = HarvestCalculation(
      id: 'calc_1',
      label: 'North wing roof',
      createdAt: DateTime(2026, 4, 20),
      roofAreaSqMeters: 80,
      rainfallMm: 100,
      rainfallPeriod: RainfallPeriod.monthly,
      roofType: RoofType.metal,
      applyFirstFlush: true,
      harvestableLiters: 7056,
      recommendedTankLiters: 7500,
      firstFlushLiters: 160,
      notes: 'Gutter seam inspected',
      reminders: const <EstimateReminder>[
        EstimateReminder(id: 'r1', title: 'Check mesh', isDone: true),
      ],
      completedMilestoneIds: const <String>['measured', 'tank_selected'],
    );

    final restored = HarvestCalculation.fromJson(original.toJson());
    expect(restored.notes, 'Gutter seam inspected');
    expect(restored.reminders.single.title, 'Check mesh');
    expect(restored.reminders.single.isDone, isTrue);
    expect(restored.completedMilestoneIds, <String>['measured', 'tank_selected']);
  });

  testWidgets('EstimateDetailScreen manages notes, reminders, ideas, milestones',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final controller =
        CalculationsController(storage: LocalStorageService(prefs));
    addTearDown(controller.dispose);
    await controller.loadSampleEstimates(now: DateTime(2026, 4, 20));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: EstimateDetailScreen(
          calculationId: 'sample_main_roof',
          calculationsController: controller,
        ),
      ),
    );

    expect(find.text('Main house roof'), findsOneWidget);
    expect(find.text('Harvestable yield'), findsOneWidget);
    expect(find.text('Recommended tank'), findsOneWidget);

    // Save updated note
    await tester.enterText(
      find.byType(TextField).first,
      'Install brass tap at tank outlet',
    );
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    expect(
      controller.findById('sample_main_roof')!.notes,
      'Install brass tap at tank outlet',
    );

    // Add reminder
    final reminderField =
        find.widgetWithText(TextField, 'Add a maintenance reminder...');
    await tester.scrollUntilVisible(
      reminderField,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(reminderField);
    await tester.pumpAndSettle();
    await tester.enterText(reminderField, 'Test overflow pipe');
    await tester.tap(find.byTooltip('Add reminder'));
    await tester.pumpAndSettle();
    expect(find.text('Test overflow pipe'), findsOneWidget);

    // Ideas section visible
    await tester.scrollUntilVisible(
      find.text('Ideas'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Ideas'), findsOneWidget);

    // Milestones progress updates from 2/4 to 3/4
    final milestoneTile = find.text('First-flush planned');
    await tester.scrollUntilVisible(
      find.text('2 / 4 completed'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('2 / 4 completed'), findsOneWidget);

    await tester.scrollUntilVisible(
      milestoneTile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(milestoneTile);
    await tester.pumpAndSettle();
    await tester.tap(milestoneTile);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('3 / 4 completed'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('3 / 4 completed'), findsOneWidget);
  });
}
