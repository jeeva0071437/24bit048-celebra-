import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rainwater_calculator/models/harvest_calculation.dart';
import 'package:rainwater_calculator/providers/calculations_controller.dart';
import 'package:rainwater_calculator/providers/checklist_controller.dart';
import 'package:rainwater_calculator/providers/scheduled_events_controller.dart';
import 'package:rainwater_calculator/screens/statistics_screen.dart';
import 'package:rainwater_calculator/services/app_statistics_service.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('AppStatisticsService computes rates for empty and populated data',
      () async {
    final ref = DateTime(2026, 4, 20);
    final calc = CalculationsController();
    final events = ScheduledEventsController();
    final checklist = ChecklistController();

    final empty = AppStatisticsService.compute(
      calculationsController: calc,
      eventsController: events,
      checklistController: checklist,
      now: ref,
    );
    expect(empty.totalEstimates, 0);
    expect(empty.taskCompletionRate, 0);
    expect(empty.milestoneCompletionRate, 0);
    expect(empty.checklistCompletionRate, 0);

    await calc.loadSampleEstimates(now: ref);
    await events.loadSampleEvents(now: ref);
    await checklist.toggle('pre_gutter_clear');
    await checklist.toggle('pre_mesh_check');

    final stats = AppStatisticsService.compute(
      calculationsController: calc,
      eventsController: events,
      checklistController: checklist,
      now: ref,
    );
    expect(stats.totalEstimates, 4);
    expect(stats.favoriteEstimates, 1);
    expect(stats.roofBreakdown[RoofType.metal], 1);
    expect(stats.tasksCount, 3);
    expect(stats.tasksCompleted, 1);
    expect(stats.milestonesCount, 1);
    expect(stats.milestonesCompleted, 0);
    expect(stats.estimateMilestonesDone, 3);
    expect(stats.estimateMilestonesTotal, 16);
    expect(stats.overdueEvents, 1);
    expect(stats.dueSoonEvents, 1);
    expect(stats.totalHelpers, 2);
    expect(stats.confirmedHelpers, 1);
    expect(stats.checklistCompleted, 2);
    expect(stats.checklistTotal, 9);
  });

  testWidgets('StatisticsScreen displays KPIs, completion rates, and breakdown',
      (tester) async {
    final ref = DateTime(2026, 4, 20);
    final calc = CalculationsController();
    final events = ScheduledEventsController();
    final checklist = ChecklistController();
    addTearDown(calc.dispose);
    addTearDown(events.dispose);
    addTearDown(checklist.dispose);

    await calc.loadSampleEstimates(now: ref);
    await events.loadSampleEvents(now: ref);
    await checklist.toggle('pre_gutter_clear');

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: StatisticsScreen(
          calculationsController: calc,
          eventsController: events,
          checklistController: checklist,
          referenceDate: ref,
        ),
      ),
    );

    expect(find.text('Statistics & rates'), findsOneWidget);
    expect(find.text('Estimates'), findsOneWidget);
    expect(find.text('Milestones'), findsOneWidget);
    expect(find.text('Completion rates'), findsOneWidget);
    expect(find.text('Scheduled tasks'), findsOneWidget);
    expect(find.text('Helper RSVP confirmed'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Estimates by roof type'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Estimates by roof type'), findsOneWidget);
  });
}
