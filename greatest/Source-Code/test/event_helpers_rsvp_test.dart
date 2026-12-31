import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/models/scheduled_event.dart';
import 'package:rainwater_calculator/providers/scheduled_events_controller.dart';
import 'package:rainwater_calculator/screens/events_screen.dart';
import 'package:rainwater_calculator/services/local_storage_service.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('ScheduledEvent round-trips helpers, roles, and RSVP statuses', () {
    final event = ScheduledEvent(
      id: 'evt_rsvp',
      title: 'Tank cleaning day',
      category: EventCategory.cleaning,
      dueDate: DateTime(2026, 5, 12),
      helpers: const <EventHelper>[
        EventHelper(
          id: 'h1',
          name: 'Asha',
          role: HelperRole.coordinator,
          rsvp: RsvpStatus.confirmed,
        ),
        EventHelper(
          id: 'h2',
          name: 'Ravi',
          role: HelperRole.tank,
          rsvp: RsvpStatus.declined,
        ),
      ],
    );

    final restored = ScheduledEvent.fromJson(event.toJson());
    expect(restored.helpers.length, 2);
    expect(restored.helpers.first.role, HelperRole.coordinator);
    expect(restored.confirmedHelperCount, 1);
    expect(restored.declinedHelperCount, 1);

    final legacy = ScheduledEvent.fromJson(<String, dynamic>{
      'id': 'legacy_2',
      'title': 'Old event',
      'category': 'inspection',
      'dueDate': '2026-05-01T00:00:00.000',
    });
    expect(legacy.helpers, isEmpty);
  });

  test('EventsController persists helper assignment, RSVP changes, and removal',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final controller = ScheduledEventsController(storage: storage);
    await controller.loadSampleEvents(now: DateTime(2026, 4, 20));

    await controller.addHelper(
      'evt_gutter_overdue',
      name: 'Meera',
      role: HelperRole.plumbing,
    );
    var event = controller.events
        .firstWhere((item) => item.id == 'evt_gutter_overdue');
    expect(event.helpers.length, 3);

    final meera = event.helpers.firstWhere((h) => h.name == 'Meera');
    await controller.updateHelperRsvp(
      'evt_gutter_overdue',
      meera.id,
      RsvpStatus.confirmed,
    );

    final reloaded = ScheduledEventsController(storage: storage);
    await reloaded.load();
    event =
        reloaded.events.firstWhere((item) => item.id == 'evt_gutter_overdue');
    expect(event.confirmedHelperCount, 2);

    await reloaded.removeHelper('evt_gutter_overdue', meera.id);
    event =
        reloaded.events.firstWhere((item) => item.id == 'evt_gutter_overdue');
    expect(event.helpers.length, 2);
  });

  testWidgets('EventsScreen helper roster assigns helper and updates RSVP',
      (tester) async {
    final controller = ScheduledEventsController();
    addTearDown(controller.dispose);
    await controller.loadSampleEvents(now: DateTime(2026, 4, 20));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: EventsScreen(
          eventsController: controller,
          referenceDate: DateTime(2026, 4, 20),
        ),
      ),
    );

    expect(find.text('1/2 confirmed'), findsOneWidget);
    await tester.tap(find.text('1/2 confirmed'));
    await tester.pumpAndSettle();

    expect(find.text('Helpers & RSVP'), findsOneWidget);
    expect(find.text('Asha'), findsOneWidget);
    expect(find.text('Ravi'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Member or helper name'),
      'Meera',
    );
    await tester.tap(find.text('Assign'));
    await tester.pumpAndSettle();
    expect(find.text('Meera'), findsOneWidget);

    await tester.tap(find.byTooltip('Update RSVP for Ravi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmed').last);
    await tester.pumpAndSettle();

    final event = controller.events
        .firstWhere((item) => item.id == 'evt_gutter_overdue');
    expect(event.confirmedHelperCount, 2);
  });
}
