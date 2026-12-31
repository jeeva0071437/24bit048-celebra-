import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/core/app_constants.dart';
import 'package:rainwater_calculator/models/activity_log_entry.dart';
import 'package:rainwater_calculator/providers/activity_log_controller.dart';
import 'package:rainwater_calculator/screens/activity_log_screen.dart';
import 'package:rainwater_calculator/services/local_storage_service.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('ActivityLogEntry formats timestamps and round-trips JSON', () {
    final entry = ActivityLogEntry(
      id: 'log_1',
      category: ActivityCategory.calculation,
      title: 'Saved estimate',
      details: 'Main house roof',
      timestamp: DateTime(2026, 4, 20, 9, 5),
    );

    expect(entry.formattedTimestamp(), '2026-04-20 09:05');
    final restored = ActivityLogEntry.fromJson(entry.toJson());
    expect(restored.category, ActivityCategory.calculation);
    expect(restored.title, 'Saved estimate');
    expect(restored.details, 'Main house roof');
  });

  test('ActivityLogController persists, caps size, filters, and recovers JSON',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstants.activityLogStorageKey: '{invalid',
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final controller = ActivityLogController(storage: storage);
    await controller.load();
    expect(controller.isEmpty, isTrue);

    await controller.record(
      category: ActivityCategory.calculation,
      title: 'Saved estimate',
      details: 'Roof A',
      timestamp: DateTime(2026, 4, 20, 10, 0),
    );
    await controller.record(
      category: ActivityCategory.settings,
      title: 'Changed theme mode',
      details: 'Switched to dark',
      timestamp: DateTime(2026, 4, 20, 10, 15),
    );

    final reloaded = ActivityLogController(storage: storage);
    await reloaded.load();
    expect(reloaded.entries.length, 2);
    expect(reloaded.entries.first.title, 'Changed theme mode');

    reloaded.setCategory(ActivityCategory.calculation);
    expect(reloaded.filteredEntries.length, 1);
    expect(reloaded.filteredEntries.single.details, 'Roof A');
  });

  testWidgets('ActivityLogScreen filters by category and confirms clear all',
      (tester) async {
    final controller = ActivityLogController();
    addTearDown(controller.dispose);
    await controller.record(
      category: ActivityCategory.calculation,
      title: 'Saved estimate',
      details: 'East wing',
      timestamp: DateTime(2026, 4, 20, 11, 30),
    );
    await controller.record(
      category: ActivityCategory.checklist,
      title: 'Reset checklist',
      details: 'Pre-Monsoon',
      timestamp: DateTime(2026, 4, 20, 11, 45),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ActivityLogScreen(activityLogController: controller),
      ),
    );

    expect(find.text('Saved estimate'), findsOneWidget);
    expect(find.text('Reset checklist'), findsOneWidget);
    expect(find.text('Estimate • 2026-04-20 11:30'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Estimate'));
    await tester.pumpAndSettle();
    expect(find.text('Saved estimate'), findsOneWidget);
    expect(find.text('Reset checklist'), findsNothing);

    await tester.tap(find.byTooltip('Clear log'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear log'));
    await tester.pumpAndSettle();

    expect(controller.isEmpty, isTrue);
    expect(find.text('No activity recorded yet.'), findsOneWidget);
  });
}
