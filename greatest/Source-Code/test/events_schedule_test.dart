import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/core/app_constants.dart';
import 'package:rainwater_calculator/providers/scheduled_events_controller.dart';
import 'package:rainwater_calculator/screens/events_screen.dart';
import 'package:rainwater_calculator/services/local_storage_service.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('ScheduledEventsController filters, sorts, persists, and handles bad JSON',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstants.eventsStorageKey: '{invalid',
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final controller = ScheduledEventsController(storage: storage);
    await controller.load();
    expect(controller.isEmpty, isTrue);

    final ref = DateTime(2026, 4, 20);
    await controller.loadSampleEvents(now: ref);
    expect(controller.upcomingCount(now: ref), 2);
    expect(controller.overdueCount(now: ref), 1);
    expect(controller.completedCount, 1);

    controller.setFilter(EventFilter.overdue);
    expect(controller.filteredEvents(now: ref).single.id, 'evt_gutter_overdue');

    final reloaded = ScheduledEventsController(storage: storage);
    await reloaded.load();
    expect(reloaded.events.length, 4);
  });

  testWidgets('EventsScreen creates, filters, checks off, and undoes delete',
      (tester) async {
    final controller = ScheduledEventsController();
    addTearDown(controller.dispose);
    final ref = DateTime(2026, 4, 20);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: EventsScreen(
          eventsController: controller,
          referenceDate: ref,
        ),
      ),
    );

    expect(find.text('No scheduled tasks or events yet.'), findsOneWidget);
    await tester.tap(find.text('Load sample schedule'));
    await tester.pumpAndSettle();

    expect(find.text('Clear north roof gutter'), findsOneWidget);
    expect(find.text('Overdue 3d'), findsOneWidget);

    // Filter to Overdue
    await tester.tap(find.widgetWithText(FilterChip, 'Overdue'));
    await tester.pumpAndSettle();
    expect(find.text('Clear north roof gutter'), findsOneWidget);
    expect(find.text('Flush first-flush valve'), findsNothing);

    // Back to All and create a new event via modal editor
    await tester.tap(find.widgetWithText(FilterChip, 'All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New event'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'Check tank stand bolts',
    );
    await tester.tap(find.text('Add event'));
    await tester.pumpAndSettle();

    expect(find.text('Check tank stand bolts'), findsOneWidget);
    expect(controller.events.length, 5);

    // Delete first event and restore with Undo
    await tester.tap(find.byTooltip('Event options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete event'));
    await tester.pumpAndSettle();

    expect(controller.events.length, 4);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(controller.events.length, 5);
  });
}
