import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/harvest_calculation.dart';
import 'package:rainwater_calculator/providers/calculations_controller.dart';
import 'package:rainwater_calculator/providers/settings_controller.dart';
import 'package:rainwater_calculator/routes/app_tabs.dart';

void main() {
  test('AppTabs defines all five persistent navigation destinations', () {
    expect(AppTabs.home, 0);
    expect(AppTabs.calculate, 1);
    expect(AppTabs.history, 2);
    expect(AppTabs.guide, 3);
    expect(AppTabs.settings, 4);
    expect(AppTabs.destinations.length, 5);
  });

  testWidgets('Bottom navigation stays persistent across all five screens',
      (tester) async {
    final settings = SettingsController();
    final calculations = CalculationsController();
    addTearDown(settings.dispose);
    addTearDown(calculations.dispose);

    await tester.pumpWidget(
      RainWaterApp(
        settingsController: settings,
        calculationsController: calculations,
        enableSplash: false,
        enableOnboarding: false,
      ),
    );

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Calculate'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Guide'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('Calculate'));
    await tester.pumpAndSettle();
    expect(find.text('Rainwater calculator'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('No saved calculations'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Guide'));
    await tester.pumpAndSettle();
    expect(find.text('Reusable checklists'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Offline-first storage'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Settings tab updates theme, units, and clears saved data',
      (tester) async {
    final settings = SettingsController();
    final calculations = CalculationsController();
    addTearDown(settings.dispose);
    addTearDown(calculations.dispose);
    await calculations.loadSampleEstimates(now: DateTime(2026, 4, 20));

    await tester.pumpWidget(
      RainWaterApp(
        settingsController: settings,
        calculationsController: calculations,
        enableSplash: false,
        enableOnboarding: false,
      ),
    );

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.dark);

    await tester.tap(find.text('Imperial (ft², in, gal)'));
    await tester.pumpAndSettle();
    expect(settings.unitSystem, UnitSystem.imperial);

    // State persists across tab switches back to Home and Settings.
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    final clearTile = find.text('Clear all estimates');
    await tester.scrollUntilVisible(
      clearTile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(clearTile);
    await tester.pumpAndSettle();
    expect(clearTile, findsOneWidget);
    await tester.tap(clearTile);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();

    expect(calculations.isEmpty, isTrue);
  });
}
