import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rainwater_calculator/models/scheduled_event.dart';
import 'package:rainwater_calculator/providers/scheduled_events_controller.dart';
import 'package:rainwater_calculator/screens/events_screen.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('ScheduledEvent migrates legacy isDone and computes due-date alerts', () {
    final now = DateTime(2026, 4, 20);
    final legacyDone = ScheduledEvent.fromJson(<String, dynamic>{
      'id': 'leg_1',
      'title': 'Old completed task',
      'category': 'cleaning',
      'dueDate': '2026-04-18T00:00:00.000',
      'isDone': true,
    });
    expect(legacyDone.status, EventStatus.completed);
    expect(legacyDone.isDone, isTrue);
    expect(legacyDone.dueAlertLabel(now), isNull);

    final dueSoon = ScheduledEvent(
      id: 'soon_1',
      title: 'Check filter mesh',
      category: EventCategory.filter,
      dueDate: DateTime(2026, 4, 23),
      status: EventStatus.inProgress,
    );
    expect(dueSoon.isDueSoon(now), isTrue);
    expect(dueSoon.dueAlertLabel(now), 'Due soon');
  });

  test('EventsController tracks progress, due alerts, and undoLastChange',
      () async {
    final ref = DateTime(2026, 4, 20);
    final controller = ScheduledEventsController();
    await controller.loadSampleEvents(now: ref);

    expect(controller.completionProgress, closeTo(0.25, 0.001));
    expect(controller.overdueCount(now: ref), 1);
    expect(controller.dueSoonCount(now: ref), 1);
    expect(controller.alertEvents(now: ref).length, 2);

    await controller.updateStatus('evt_gutter_overdue', EventStatus.completed);
    expect(controller.completionProgress, closeTo(0.5, 0.001));
    expect(controller.canUndo, isTrue);

    await controller.undoLastChange();
    expect(controller.completionProgress, closeTo(0.25, 0.001));
    expect(controller.canUndo, isFalse);
  });

  testWidgets('EventsScreen shows progress, alerts, status update, and undo',
      (tester) async {
    final ref = DateTime(2026, 4, 20);
    final controller = ScheduledEventsController();
    addTearDown(controller.dispose);
    await controller.loadSampleEvents(now: ref);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: EventsScreen(
          eventsController: controller,
          referenceDate: ref,
        ),
      ),
    );

    expect(find.text('Progress: 1 / 4 (25%)'), findsOneWidget);
    expect(
      find.text('2 due-date alerts: 1 overdue, 1 due soon'),
      findsOneWidget,
    );

    // Change status of overdue task to Blocked and undo via SnackBar
    await tester.tap(find.byTooltip('Change status for Clear north roof gutter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blocked').last);
    await tester.pumpAndSettle();

    expect(
      controller.events
          .firstWhere((e) => e.id == 'evt_gutter_overdue')
          .status,
      EventStatus.blocked,
    );

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(
      controller.events
          .firstWhere((e) => e.id == 'evt_gutter_overdue')
          .status,
      EventStatus.todo,
    );
  });
}
