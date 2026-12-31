import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rainwater_calculator/models/scheduled_event.dart';
import 'package:rainwater_calculator/providers/calculations_controller.dart';
import 'package:rainwater_calculator/providers/scheduled_events_controller.dart';
import 'package:rainwater_calculator/screens/events_screen.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('ScheduledEvent round-trips kind, priority, and linked estimate ID', () {
    final original = ScheduledEvent(
      id: 'evt_1',
      title: 'Commission tank valve',
      category: EventCategory.seasonal,
      kind: EventKind.milestone,
      priority: EventPriority.high,
      linkedCalculationId: 'sample_main_roof',
      dueDate: DateTime(2026, 5, 1),
    );

    final restored = ScheduledEvent.fromJson(original.toJson());
    expect(restored.kind, EventKind.milestone);
    expect(restored.priority, EventPriority.high);
    expect(restored.linkedCalculationId, 'sample_main_roof');

    // Backward-compatible defaults for older stored records
    final legacy = ScheduledEvent.fromJson(<String, dynamic>{
      'id': 'legacy_1',
      'title': 'Old task',
      'category': 'cleaning',
      'dueDate': '2026-05-01T00:00:00.000',
    });
    expect(legacy.kind, EventKind.task);
    expect(legacy.priority, EventPriority.medium);
    expect(legacy.linkedCalculationId, isNull);
  });

  test('EventsController breaks date ties by priority and filters linked ID',
      () async {
    final controller = ScheduledEventsController();
    final sameDate = DateTime(2026, 5, 10);

    await controller.add(
      ScheduledEvent(
        id: 'low',
        title: 'Low task',
        category: EventCategory.cleaning,
        priority: EventPriority.low,
        linkedCalculationId: 'calc_a',
        dueDate: sameDate,
      ),
    );
    await controller.add(
      ScheduledEvent(
        id: 'high',
        title: 'High milestone',
        category: EventCategory.seasonal,
        kind: EventKind.milestone,
        priority: EventPriority.high,
        linkedCalculationId: 'calc_a',
        dueDate: sameDate,
      ),
    );

    final sorted = controller.filteredEvents(now: DateTime(2026, 5, 1));
    expect(sorted.first.id, 'high');
    expect(controller.eventsForCalculation('calc_a').length, 2);
  });

  testWidgets(
      'EventsScreen creates high-priority linked milestone and opens estimate',
      (tester) async {
    final calcController = CalculationsController();
    final eventsController = ScheduledEventsController();
    addTearDown(calcController.dispose);
    addTearDown(eventsController.dispose);
    await calcController.loadSampleEstimates(now: DateTime(2026, 4, 20));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: EventsScreen(
          eventsController: eventsController,
          calculationsController: calcController,
          referenceDate: DateTime(2026, 4, 20),
        ),
      ),
    );

    await tester.tap(find.text('New event'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Milestone'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'Install overflow mesh',
    );
    await tester.tap(find.text('High'));
    await tester.pumpAndSettle();

    // Link to Main house roof
    await tester.tap(find.byType(DropdownButtonFormField<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Main house roof').last);
    await tester.pumpAndSettle();

    final submitBtn = find.text('Add event');
    await tester.ensureVisible(submitBtn);
    await tester.pumpAndSettle();
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(find.text('Install overflow mesh'), findsOneWidget);
    expect(find.text('High priority'), findsOneWidget);
    expect(find.text('Main house roof'), findsOneWidget);

    await tester.tap(find.text('Main house roof'));
    await tester.pumpAndSettle();
    expect(find.text('Harvestable yield'), findsOneWidget);
  });
}
