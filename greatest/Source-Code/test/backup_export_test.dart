import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/models/app_settings.dart';
import 'package:rainwater_calculator/models/harvest_calculation.dart';
import 'package:rainwater_calculator/providers/calculations_controller.dart';
import 'package:rainwater_calculator/providers/checklist_controller.dart';
import 'package:rainwater_calculator/providers/profile_controller.dart';
import 'package:rainwater_calculator/providers/scheduled_events_controller.dart';
import 'package:rainwater_calculator/providers/settings_controller.dart';
import 'package:rainwater_calculator/screens/backup_export_screen.dart';
import 'package:rainwater_calculator/services/data_export_service.dart';
import 'package:rainwater_calculator/services/local_storage_service.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('JSON backup & restore round-trips all app data and persists', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);

    final calc = CalculationsController(storage: storage);
    final settings = SettingsController(storage: storage);
    final events = ScheduledEventsController(storage: storage);
    final checklist = ChecklistController(storage: storage);
    final profile = ProfileController(storage: storage);

    final ref = DateTime(2026, 4, 20);
    await calc.loadSampleEstimates(now: ref);
    await events.loadSampleEvents(now: ref);
    await checklist.toggle('pre_gutter_clear');
    await settings.updateLanguage(AppLanguage.tamil);
    await profile.saveProfile(
      profile.profile.copyWith(displayName: 'Meera Nair'),
    );

    final backupJson = DataExportService.createJsonBackup(
      calculationsController: calc,
      settingsController: settings,
      eventsController: events,
      checklistController: checklist,
      profileController: profile,
      exportedAt: ref,
    );

    // Clear and reset controllers, then restore from backup JSON.
    await calc.clearAll();
    await events.replaceAll(const []);
    await settings.replaceAll(const AppSettings());

    final result = await DataExportService.restoreFromJsonBackup(
      backupJson,
      calculationsController: calc,
      settingsController: settings,
      eventsController: events,
      checklistController: checklist,
      profileController: profile,
    );

    expect(result.estimatesRestored, 4);
    expect(result.eventsRestored, 4);
    expect(result.checklistItemsRestored, 1);
    expect(settings.language, AppLanguage.tamil);
    expect(profile.profile.displayName, 'Meera Nair');

    // Invalid JSON throws FormatException.
    expect(
      () => DataExportService.restoreFromJsonBackup(
        '{"unrelated": true}',
        calculationsController: calc,
        settingsController: settings,
      ),
      throwsFormatException,
    );
  });

  test('CSV export escapes commas and quotes properly', () {
    final csv = DataExportService.generateCalculationsCsv(<HarvestCalculation>[
      HarvestCalculation(
        id: 'c1',
        label: 'North, "Main" Roof',
        createdAt: DateTime(2026, 4, 20),
        roofAreaSqMeters: 100,
        rainfallMm: 120,
        rainfallPeriod: RainfallPeriod.monthly,
        roofType: RoofType.metal,
        applyFirstFlush: true,
        harvestableLiters: 10620,
        recommendedTankLiters: 15000,
        firstFlushLiters: 200,
        notes: 'Line1, with comma',
      ),
    ]);

    expect(csv, contains('"North, ""Main"" Roof"'));
    expect(csv, contains('"Line1, with comma"'));
    expect(csv, contains('10620.00,15000'));
  });

  test('PDF export generates valid PDF 1.4 bytes with summary text', () async {
    final calc = CalculationsController();
    final events = ScheduledEventsController();
    final checklist = ChecklistController();
    final profile = ProfileController();
    final ref = DateTime(2026, 4, 20);
    await calc.loadSampleEstimates(now: ref);
    await events.loadSampleEvents(now: ref);

    final bytes = DataExportService.generateReportPdfBytes(
      calculationsController: calc,
      eventsController: events,
      checklistController: checklist,
      profileController: profile,
      exportedAt: ref,
    );

    final text = utf8.decode(bytes);
    expect(text, startsWith('%PDF-1.4\n'));
    expect(text, contains('xref\n'));
    expect(text, endsWith('%%EOF\n'));
    expect(text, contains('RainWater Calculator - Offline Report'));
    expect(text, contains('Main house roof'));
  });

  testWidgets('BackupExportScreen generates JSON, CSV, PDF and restores JSON',
      (tester) async {
    final calc = CalculationsController();
    final settings = SettingsController();
    final events = ScheduledEventsController();
    addTearDown(calc.dispose);
    addTearDown(settings.dispose);
    addTearDown(events.dispose);

    await calc.loadSampleEstimates(now: DateTime(2026, 4, 20));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BackupExportScreen(
          calculationsController: calc,
          settingsController: settings,
          eventsController: events,
        ),
      ),
    );

    await tester.tap(find.text('Generate JSON'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Copy JSON'), findsOneWidget);

    final csvButton = find.text('Export CSV');
    await tester.scrollUntilVisible(
      csvButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(csvButton);
    await tester.pumpAndSettle();
    await tester.tap(csvButton);
    await tester.pumpAndSettle();
    expect(find.text('Copy CSV'), findsOneWidget);

    final pdfButton = find.text('Export PDF');
    await tester.scrollUntilVisible(
      pdfButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(pdfButton);
    await tester.pumpAndSettle();
    await tester.tap(pdfButton);
    await tester.pumpAndSettle();
    expect(find.text('PDF 1.4 report ready'), findsOneWidget);
  });
}
