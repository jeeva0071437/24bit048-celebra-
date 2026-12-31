import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/core/app_constants.dart';
import 'package:rainwater_calculator/models/user_profile.dart';
import 'package:rainwater_calculator/providers/calculations_controller.dart';
import 'package:rainwater_calculator/providers/checklist_controller.dart';
import 'package:rainwater_calculator/providers/profile_controller.dart';
import 'package:rainwater_calculator/providers/scheduled_events_controller.dart';
import 'package:rainwater_calculator/screens/profile_screen.dart';
import 'package:rainwater_calculator/services/local_storage_service.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('UserProfile computes initials and round-trips JSON', () {
    const profile = UserProfile(
      displayName: 'Asha Patel',
      householdName: 'Green Villa',
      location: 'Coimbatore',
      householdSize: 5,
      dailyTargetLiters: 120,
      bio: 'Tracking rooftop storage.',
    );

    expect(profile.initials, 'AP');
    final restored = UserProfile.fromJson(profile.toJson());
    expect(restored.displayName, 'Asha Patel');
    expect(restored.householdSize, 5);
    expect(restored.dailyTargetLiters, 120);
  });

  test('ProfileController persists updates and handles malformed JSON',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstants.profileStorageKey: '{bad json',
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);

    final controller = ProfileController(storage: storage);
    await controller.load();
    expect(controller.profile.displayName, 'RainWater Planner');

    await controller.saveProfile(
      controller.profile.copyWith(displayName: 'Meera Nair', householdSize: 3),
    );

    final reloaded = ProfileController(storage: storage);
    await reloaded.load();
    expect(reloaded.profile.displayName, 'Meera Nair');
    expect(reloaded.profile.initials, 'MN');
    expect(reloaded.profile.householdSize, 3);
  });

  testWidgets('ProfileScreen edits personal details and shows statistics',
      (tester) async {
    final ref = DateTime(2026, 4, 20);
    final profile = ProfileController();
    final calc = CalculationsController();
    final events = ScheduledEventsController();
    final checklist = ChecklistController();
    addTearDown(profile.dispose);
    addTearDown(calc.dispose);
    addTearDown(events.dispose);
    addTearDown(checklist.dispose);

    await calc.loadSampleEstimates(now: ref);
    await events.loadSampleEvents(now: ref);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ProfileScreen(
          profileController: profile,
          calculationsController: calc,
          eventsController: events,
          checklistController: checklist,
          referenceDate: ref,
        ),
      ),
    );

    expect(find.text('RainWater Planner'), findsOneWidget);
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Display name'),
      'Jeeva Kumar',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Household name (optional)'),
      'Terrace Home',
    );
    final saveButton = find.text('Save profile');
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Jeeva Kumar'), findsOneWidget);
    expect(find.text('JK'), findsOneWidget);
    expect(find.text('Terrace Home'), findsOneWidget);
  });
}
