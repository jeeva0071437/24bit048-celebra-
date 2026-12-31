import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/providers/activity_log_controller.dart';
import 'package:rainwater_calculator/providers/calculations_controller.dart';
import 'package:rainwater_calculator/providers/checklist_controller.dart';
import 'package:rainwater_calculator/providers/profile_controller.dart';
import 'package:rainwater_calculator/providers/scheduled_events_controller.dart';
import 'package:rainwater_calculator/providers/settings_controller.dart';
import 'package:rainwater_calculator/screens/activity_log_screen.dart';
import 'package:rainwater_calculator/screens/backup_export_screen.dart';
import 'package:rainwater_calculator/screens/calculator_screen.dart';
import 'package:rainwater_calculator/screens/dashboard_screen.dart';
import 'package:rainwater_calculator/screens/estimate_detail_screen.dart';
import 'package:rainwater_calculator/screens/events_screen.dart';
import 'package:rainwater_calculator/screens/guide_screen.dart';
import 'package:rainwater_calculator/screens/history_screen.dart';
import 'package:rainwater_calculator/screens/profile_screen.dart';
import 'package:rainwater_calculator/screens/settings_screen.dart';
import 'package:rainwater_calculator/screens/statistics_screen.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  Future<void> pumpAtSize(
    WidgetTester tester, {
    required Size size,
    required Widget child,
    Brightness brightness = Brightness.light,
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode:
              brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
          home: child,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('All main and secondary screens render without overflow on mobile (360x740 @ 1.3x)',
      (tester) async {
    final ref = DateTime(2026, 4, 20);
    final calc = CalculationsController();
    final events = ScheduledEventsController();
    final checklist = ChecklistController();
    final settings = SettingsController();
    final profile = ProfileController();
    final log = ActivityLogController();
    addTearDown(calc.dispose);
    addTearDown(events.dispose);
    addTearDown(checklist.dispose);
    addTearDown(settings.dispose);
    addTearDown(profile.dispose);
    addTearDown(log.dispose);

    await calc.loadSampleEstimates(now: ref);
    await events.loadSampleEvents(now: ref);

    final screens = <Widget>[
      DashboardScreen(
        onCalculate: () {},
        calculationsController: calc,
        eventsController: events,
        checklistController: checklist,
        referenceDate: ref,
      ),
      CalculatorScreen(calculationsController: calc),
      HistoryScreen(calculationsController: calc),
      GuideScreen(checklistController: checklist),
      SettingsScreen(
        settingsController: settings,
        calculationsController: calc,
        profileController: profile,
        eventsController: events,
        checklistController: checklist,
        activityLogController: log,
      ),
      EventsScreen(
        eventsController: events,
        calculationsController: calc,
        referenceDate: ref,
      ),
      EstimateDetailScreen(
        calculationId: 'sample_main_roof',
        calculationsController: calc,
        eventsController: events,
      ),
      StatisticsScreen(
        calculationsController: calc,
        eventsController: events,
        checklistController: checklist,
        referenceDate: ref,
      ),
      ProfileScreen(
        profileController: profile,
        calculationsController: calc,
        eventsController: events,
        checklistController: checklist,
        referenceDate: ref,
      ),
      ActivityLogScreen(activityLogController: log),
      BackupExportScreen(
        calculationsController: calc,
        settingsController: settings,
        eventsController: events,
      ),
    ];

    for (final screen in screens) {
      await pumpAtSize(
        tester,
        size: const Size(360, 740),
        textScale: 1.3,
        child: screen,
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'Overflow on ${screen.runtimeType}',
      );
    }
  });

  testWidgets('App shell renders cleanly on Chrome desktop (1280x800) in dark mode',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final settings = SettingsController();
    final calc = CalculationsController();
    addTearDown(settings.dispose);
    addTearDown(calc.dispose);
    await settings.updateThemeMode(ThemeMode.dark);
    await calc.loadSampleEstimates(now: DateTime(2026, 4, 20));

    await tester.pumpWidget(
      RainWaterApp(
        settingsController: settings,
        calculationsController: calc,
        enableSplash: false,
        enableOnboarding: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('AppTheme light & dark ColorSchemes meet WCAG AA text contrast', () {
    for (final theme in <ThemeData>[AppTheme.light, AppTheme.dark]) {
      final cs = theme.colorScheme;
      expect(
        _contrastRatio(cs.onSurface, cs.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(cs.onPrimary, cs.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(cs.onPrimaryContainer, cs.primaryContainer),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(cs.onSecondaryContainer, cs.secondaryContainer),
        greaterThanOrEqualTo(4.5),
      );
    }
  });
}

double _contrastRatio(Color fg, Color bg) {
  final l1 = fg.computeLuminance();
  final l2 = bg.computeLuminance();
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}
