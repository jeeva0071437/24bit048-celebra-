import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/models/app_settings.dart';
import 'package:rainwater_calculator/providers/calculations_controller.dart';
import 'package:rainwater_calculator/providers/settings_controller.dart';
import 'package:rainwater_calculator/screens/settings_screen.dart';
import 'package:rainwater_calculator/services/local_storage_service.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('AppSettings serializes reminders, language, and privacy preferences',
      () {
    const original = AppSettings(
      themeMode: ThemeMode.dark,
      remindersEnabled: false,
      reminderLeadDays: 7,
      language: AppLanguage.tamil,
      activityLoggingEnabled: false,
    );

    final restored = AppSettings.fromJson(original.toJson());
    expect(restored.themeMode, ThemeMode.dark);
    expect(restored.remindersEnabled, isFalse);
    expect(restored.reminderLeadDays, 7);
    expect(restored.language, AppLanguage.tamil);
    expect(restored.activityLoggingEnabled, isFalse);

    // Invalid lead days & unknown language fall back safely.
    final fallback = AppSettings.fromJson(<String, dynamic>{
      'reminderLeadDays': 99,
      'language': 'klingon',
    });
    expect(fallback.reminderLeadDays, 3);
    expect(fallback.language, AppLanguage.english);
    expect(fallback.remindersEnabled, isTrue);
    expect(fallback.activityLoggingEnabled, isTrue);
  });

  test('SettingsController persists reminder, language, and privacy changes',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);

    final controller = SettingsController(storage: storage);
    await controller.updateRemindersEnabled(false);
    await controller.updateReminderLeadDays(14);
    await controller.updateLanguage(AppLanguage.hindi);
    await controller.updateActivityLoggingEnabled(false);

    final reloaded = SettingsController(storage: storage);
    await reloaded.load();
    expect(reloaded.remindersEnabled, isFalse);
    expect(reloaded.reminderLeadDays, 14);
    expect(reloaded.language, AppLanguage.hindi);
    expect(reloaded.activityLoggingEnabled, isFalse);
  });

  testWidgets(
      'SettingsScreen renders theme, reminders, language, storage, privacy, About',
      (tester) async {
    final settings = SettingsController();
    final calculations = CalculationsController();
    addTearDown(settings.dispose);
    addTearDown(calculations.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: SettingsScreen(
          settingsController: settings,
          calculationsController: calculations,
        ),
      ),
    );

    expect(find.text('Theme'), findsOneWidget);

    // Reminders section: switch lead days and toggle off
    final leadSeven = find.text('7 days');
    await tester.scrollUntilVisible(
      leadSeven,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(leadSeven);
    await tester.pumpAndSettle();
    await tester.tap(leadSeven);
    await tester.pumpAndSettle();
    expect(settings.reminderLeadDays, 7);

    final remindersToggle = find.text('Due-date reminders');
    await tester.scrollUntilVisible(
      remindersToggle,
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(remindersToggle);
    await tester.pumpAndSettle();
    await tester.tap(remindersToggle);
    await tester.pumpAndSettle();
    expect(settings.remindersEnabled, isFalse);

    // Language dropdown
    final languageField = find.byType(DropdownButtonFormField<AppLanguage>);
    await tester.scrollUntilVisible(
      languageField,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(languageField);
    await tester.pumpAndSettle();
    await tester.tap(languageField);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppLanguage.spanish.label).last);
    await tester.pumpAndSettle();
    expect(settings.language, AppLanguage.spanish);

    // Privacy dialog
    final privacyTile = find.text('Privacy notice');
    await tester.scrollUntilVisible(
      privacyTile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(privacyTile);
    await tester.pumpAndSettle();
    await tester.tap(privacyTile);
    await tester.pumpAndSettle();
    expect(find.text('Privacy & offline storage'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    // About section
    final aboutTile = find.text('App details & licenses');
    await tester.scrollUntilVisible(
      aboutTile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(aboutTile, findsOneWidget);
  });
}
