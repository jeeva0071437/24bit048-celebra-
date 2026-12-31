import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/core/app_constants.dart';
import 'package:rainwater_calculator/providers/calculations_controller.dart';
import 'package:rainwater_calculator/providers/checklist_controller.dart';
import 'package:rainwater_calculator/screens/guide_screen.dart';
import 'package:rainwater_calculator/screens/history_screen.dart';
import 'package:rainwater_calculator/services/local_storage_service.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('ChecklistController persists toggles, custom items, and resets',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);

    final controller = ChecklistController(storage: storage);
    await controller.toggle('pre_gutter_clear');
    await controller.addCustomItem('Check rooftop solar drip',
        season: 'Pre-Monsoon');
    expect(controller.completedIds.contains('pre_gutter_clear'), isTrue);
    expect(controller.customItems.length, 1);

    final reloaded = ChecklistController(storage: storage);
    await reloaded.load();
    expect(reloaded.isCompleted('pre_gutter_clear'), isTrue);
    expect(reloaded.customItems.single.title, 'Check rooftop solar drip');

    reloaded.setSeason('Pre-Monsoon');
    await reloaded.resetVisible();
    expect(reloaded.completedVisibleCount, 0);
  });

  test('ChecklistController recovers safely from malformed JSON', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstants.checklistStorageKey: '{bad json',
    });
    final prefs = await SharedPreferences.getInstance();
    final controller = ChecklistController(storage: LocalStorageService(prefs));
    await controller.load();
    expect(controller.completedIds, isEmpty);
    expect(controller.customItems, isEmpty);
  });

  testWidgets('HistoryScreen favourites chip filters starred estimates',
      (tester) async {
    final controller = CalculationsController();
    addTearDown(controller.dispose);
    await controller.loadSampleEstimates(now: DateTime(2026, 4, 20));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HistoryScreen(calculationsController: controller),
      ),
    );

    await tester.tap(find.widgetWithText(FilterChip, 'Favourites'));
    await tester.pumpAndSettle();
    expect(find.text('1 estimate'), findsOneWidget);
    expect(find.text('Main house roof'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove favorite'));
    await tester.pumpAndSettle();
    expect(find.text('0 estimates'), findsOneWidget);
  });

  testWidgets('GuideScreen tracks, filters, extends, and resets checklists',
      (tester) async {
    final controller = ChecklistController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: GuideScreen(checklistController: controller),
      ),
    );

    expect(find.text('0 / 9 completed'), findsOneWidget);

    await tester.tap(find.text('Clear leaves from gutters & valleys'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 9 completed'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Pre-Monsoon'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 3 completed'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Add a reusable checklist item...'),
      'Verify sump cover latch',
    );
    await tester.tap(find.byTooltip('Add checklist item'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 4 completed'), findsOneWidget);
    expect(find.text('Verify sump cover latch'), findsOneWidget);

    await tester.tap(find.text('Reset checklist'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 4 completed'), findsOneWidget);
  });
}
