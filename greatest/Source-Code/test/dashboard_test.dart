import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/core/app_constants.dart';
import 'package:rainwater_calculator/models/harvest_calculation.dart';
import 'package:rainwater_calculator/providers/calculations_controller.dart';
import 'package:rainwater_calculator/screens/dashboard_screen.dart';
import 'package:rainwater_calculator/services/local_storage_service.dart';
import 'package:rainwater_calculator/services/seasonal_schedule_service.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('SeasonalScheduleService sorts upcoming countdowns deterministically', () {
    final milestones = SeasonalScheduleService.upcomingMilestones(
      now: DateTime(2026, 4, 20),
    );

    expect(milestones.length, 4);
    expect(milestones.first.id, 'first_flush');
    expect(milestones.first.daysRemaining, 11);
    expect(milestones.first.isUrgent, isTrue);

    for (var i = 1; i < milestones.length; i++) {
      expect(
        milestones[i].daysRemaining,
        greaterThanOrEqualTo(milestones[i - 1].daysRemaining),
      );
    }
  });

  test('CalculationsController filters, aggregates KPIs, and persists JSON',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);

    final controller = CalculationsController(storage: storage);
    await controller.loadSampleEstimates(now: DateTime(2026, 5, 20));
    expect(controller.filteredCount, 4);
    expect(controller.totalYieldLiters, greaterThan(0));
    expect(controller.largestTankLiters, greaterThanOrEqualTo(500));

    controller.setRoofFilter(RoofType.metal);
    expect(controller.filteredCount, 1);
    expect(controller.filteredCalculations.single.roofType, RoofType.metal);

    final reloaded = CalculationsController(storage: storage);
    await reloaded.load();
    expect(reloaded.calculations.length, 4);
  });

  test('CalculationsController handles malformed stored JSON safely', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstants.calculationsStorageKey: '{bad json',
    });
    final prefs = await SharedPreferences.getInstance();
    final controller =
        CalculationsController(storage: LocalStorageService(prefs));

    await controller.load();
    expect(controller.isEmpty, isTrue);
  });

  testWidgets(
      'Dashboard renders countdowns, filters, stats, recent activity, and detail sheet',
      (tester) async {
    final controller = CalculationsController();
    addTearDown(controller.dispose);
    final referenceDate = DateTime(2026, 4, 20);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: DashboardScreen(
            onCalculate: () {},
            calculationsController: controller,
            referenceDate: referenceDate,
          ),
        ),
      ),
    );

    expect(find.text('Maintenance countdowns'), findsOneWidget);
    expect(find.text('First-flush check'), findsOneWidget);
    expect(find.text('11 days'), findsOneWidget);
    expect(find.text('42 days'), findsNWidgets(2));

    await tester.scrollUntilVisible(
      find.text('Statistics'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Statistics'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Recent activity'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Recent activity'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Load sample estimates'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Load sample estimates'));
    await tester.pumpAndSettle();

    expect(find.text('Main house roof'), findsOneWidget);
    expect(find.text('Terrace & garage slab'), findsOneWidget);

    final metalChip = find.widgetWithText(FilterChip, 'Metal / Sheet');
    await tester.scrollUntilVisible(
      metalChip,
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(metalChip);
    await tester.pumpAndSettle();
    await tester.tap(metalChip);
    await tester.pumpAndSettle();

    expect(controller.filteredCount, 1);
    await tester.scrollUntilVisible(
      find.text('Filtered to Metal / Sheet'),
      -100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Filtered to Metal / Sheet'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Main house roof'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Main house roof'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Main house roof'));
    await tester.pumpAndSettle();

    expect(find.text('Harvestable yield'), findsOneWidget);
    expect(find.text('Recommended tank'), findsOneWidget);
    expect(find.byTooltip('Delete estimate'), findsOneWidget);
  });
}
