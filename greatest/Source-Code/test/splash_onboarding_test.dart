import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/app_settings.dart';
import 'package:rainwater_calculator/providers/settings_controller.dart';
import 'package:rainwater_calculator/services/local_storage_service.dart';

void main() {
  test('AppSettings defaults hasCompletedOnboarding to false when omitted', () {
    final parsed = AppSettings.fromJson(<String, dynamic>{
      'themeMode': 'dark',
      'unitSystem': 'imperial',
    });

    expect(parsed.themeMode, ThemeMode.dark);
    expect(parsed.hasCompletedOnboarding, isFalse);

    final json = parsed.copyWith(hasCompletedOnboarding: true).toJson();
    expect(json['hasCompletedOnboarding'], isTrue);
  });

  testWidgets('Fresh launch transitions splash -> onboarding -> Skip to home',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final controller = SettingsController(storage: LocalStorageService(prefs));
    addTearDown(controller.dispose);
    await controller.load();

    await tester.pumpWidget(
      RainWaterApp(
        settingsController: controller,
        splashDuration: const Duration(milliseconds: 200),
      ),
    );

    expect(find.text('RainWater Calculator'), findsOneWidget);
    expect(find.text('Offline rooftop rainwater planner'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(find.text('Estimate rooftop yield'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(controller.hasCompletedOnboarding, isTrue);
    expect(find.text('RainWater'), findsOneWidget);
    expect(find.text('Calculate'), findsOneWidget);
  });

  testWidgets('Onboarding walks through all 3 pages and completes on Get started',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final controller = SettingsController(storage: LocalStorageService(prefs));
    addTearDown(controller.dispose);
    await controller.load();

    await tester.pumpWidget(
      RainWaterApp(
        settingsController: controller,
        enableSplash: false,
      ),
    );

    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('Estimate rooftop yield'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.text('Size the right storage tank'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.text('Private and offline-first'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(controller.hasCompletedOnboarding, isTrue);
    expect(find.text('RainWater'), findsOneWidget);
  });

  testWidgets('Returning user skips onboarding after splash', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final controller = SettingsController(storage: LocalStorageService(prefs));
    addTearDown(controller.dispose);
    await controller.completeOnboarding();

    await tester.pumpWidget(
      RainWaterApp(
        settingsController: controller,
        splashDuration: const Duration(milliseconds: 150),
      ),
    );

    expect(find.text('RainWater Calculator'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('Skip'), findsNothing);
    expect(find.text('RainWater'), findsOneWidget);
  });

  testWidgets('Welcome guide can be replayed from settings sheet',
      (tester) async {
    final controller = SettingsController();
    addTearDown(controller.dispose);
    await controller.completeOnboarding();

    await tester.pumpWidget(
      RainWaterApp(
        settingsController: controller,
        enableSplash: false,
      ),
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

    final replayTile = find.text('Welcome guide');
    await tester.ensureVisible(replayTile);
    await tester.pumpAndSettle();
    await tester.tap(replayTile);
    await tester.pumpAndSettle();

    expect(find.text('Estimate rooftop yield'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
  });
}
