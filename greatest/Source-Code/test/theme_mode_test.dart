import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/core/app_constants.dart';
import 'package:rainwater_calculator/models/harvest_calculation.dart';
import 'package:rainwater_calculator/providers/settings_controller.dart';
import 'package:rainwater_calculator/services/local_storage_service.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('AppTheme configures Material 3 light and dark themes', () {
    expect(AppTheme.light.useMaterial3, isTrue);
    expect(AppTheme.light.brightness, Brightness.light);
    expect(AppTheme.dark.useMaterial3, isTrue);
    expect(AppTheme.dark.brightness, Brightness.dark);
  });

  test('SettingsController persists theme and unit preferences', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);

    final controller = SettingsController(storage: storage);
    await controller.load();
    expect(controller.themeMode, ThemeMode.system);
    expect(controller.unitSystem, UnitSystem.metric);

    await controller.updateThemeMode(ThemeMode.dark);
    await controller.updateUnitSystem(UnitSystem.imperial);

    final reloaded = SettingsController(storage: storage);
    await reloaded.load();
    expect(reloaded.themeMode, ThemeMode.dark);
    expect(reloaded.unitSystem, UnitSystem.imperial);
  });

  test('SettingsController falls back cleanly on malformed JSON', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstants.settingsStorageKey: '{not valid json',
    });
    final prefs = await SharedPreferences.getInstance();
    final controller = SettingsController(storage: LocalStorageService(prefs));

    await controller.load();
    expect(controller.themeMode, ThemeMode.system);
    expect(controller.unitSystem, UnitSystem.metric);

    // Ensure unknown enum names also fall back cleanly.
    await prefs.setString(
      AppConstants.settingsStorageKey,
      jsonEncode(<String, String>{
        'themeMode': 'unknown_mode',
        'unitSystem': 'unknown_unit',
      }),
    );
    await controller.load();
    expect(controller.themeMode, ThemeMode.system);
    expect(controller.unitSystem, UnitSystem.metric);
  });

  testWidgets('Theme sheet switches light, dark, and system modes',
      (tester) async {
    final controller = SettingsController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      RainWaterApp(
        settingsController: controller,
        enableSplash: false,
        enableOnboarding: false,
      ),
    );
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );

    await tester.scrollUntilVisible(
      find.text('Theme mode'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Theme mode'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Theme mode'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );

    await tester.tap(find.text('System default'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
  });
}
