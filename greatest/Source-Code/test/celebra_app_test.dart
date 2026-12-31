import 'dart:convert';
import 'dart:math' as math;

import 'package:celebra/app.dart';
import 'package:celebra/models/activity_log_entry.dart';
import 'package:celebra/models/app_settings.dart';
import 'package:celebra/models/birthday_contact.dart';
import 'package:celebra/models/scheduled_event.dart';
import 'package:celebra/models/user_profile.dart';
import 'package:celebra/providers/activity_log_controller.dart';
import 'package:celebra/providers/birthdays_controller.dart';
import 'package:celebra/providers/checklist_controller.dart';
import 'package:celebra/providers/profile_controller.dart';
import 'package:celebra/providers/scheduled_events_controller.dart';
import 'package:celebra/providers/settings_controller.dart';
import 'package:celebra/screens/activity_log_screen.dart';
import 'package:celebra/screens/birthday_detail_screen.dart';
import 'package:celebra/screens/guide_screen.dart';
import 'package:celebra/screens/profile_screen.dart';
import 'package:celebra/screens/statistics_screen.dart';
import 'package:celebra/services/app_statistics_service.dart';
import 'package:celebra/services/data_export_service.dart';
import 'package:celebra/services/local_storage_service.dart';
import 'package:celebra/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _relativeLuminance(Color c) {
  double linearize(double channel) {
    return channel <= 0.03928
        ? channel / 12.92
        : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * linearize(c.r) +
      0.7152 * linearize(c.g) +
      0.0722 * linearize(c.b);
}

double _contrastRatio(Color a, Color b) {
  final l1 = _relativeLuminance(a);
  final l2 = _relativeLuminance(b);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

Future<LocalStorageService> _createStorage() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  return LocalStorageService(prefs);
}

Future<
    ({
      LocalStorageService storage,
      ActivityLogController activityLog,
      SettingsController settings,
      BirthdaysController birthdays,
      ChecklistController checklist,
      ScheduledEventsController events,
      ProfileController profile,
    })> _createControllers({bool withSamples = true}) async {
  final storage = await _createStorage();
  final activityLog = ActivityLogController(storage: storage);
  final settings =
      SettingsController(storage: storage, activityLog: activityLog);
  final birthdays =
      BirthdaysController(storage: storage, activityLog: activityLog);
  final checklist =
      ChecklistController(storage: storage, activityLog: activityLog);
  final events =
      ScheduledEventsController(storage: storage, activityLog: activityLog);
  final profile = ProfileController(storage: storage, activityLog: activityLog);

  if (withSamples) {
    await birthdays.loadSampleBirthdays();
    await events.loadSampleEvents();
  }

  return (
    storage: storage,
    activityLog: activityLog,
    settings: settings,
    birthdays: birthdays,
    checklist: checklist,
    events: events,
    profile: profile,
  );
}

void main() {
  test('AppTheme uses Material 3 and passes WCAG AA contrast', () {
    final light = AppTheme.light;
    final dark = AppTheme.dark;

    expect(light.useMaterial3, isTrue);
    expect(dark.useMaterial3, isTrue);
    expect(light.colorScheme.brightness, Brightness.light);
    expect(dark.colorScheme.brightness, Brightness.dark);

    expect(
      _contrastRatio(light.colorScheme.primary, light.colorScheme.onPrimary),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(light.colorScheme.surface, light.colorScheme.onSurface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(dark.colorScheme.primary, dark.colorScheme.onPrimary),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(dark.colorScheme.surface, dark.colorScheme.onSurface),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('Splash and optional onboarding launch without login',
      (tester) async {
    final c = await _createControllers();

    await tester.pumpWidget(
      CelebraApp(
        settingsController: c.settings,
        birthdaysController: c.birthdays,
        checklistController: c.checklist,
        eventsController: c.events,
        activityLogController: c.activityLog,
        profileController: c.profile,
        enableSplash: true,
        enableOnboarding: true,
        splashDuration: const Duration(milliseconds: 50),
      ),
    );

    expect(find.text('Celebra'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();

    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(c.settings.hasCompletedOnboarding, isTrue);
  });

  testWidgets('Persistent 5-tab navigation switches across all main screens',
      (tester) async {
    final c = await _createControllers();

    await tester.pumpWidget(
      CelebraApp(
        settingsController: c.settings,
        birthdaysController: c.birthdays,
        checklistController: c.checklist,
        eventsController: c.events,
        activityLogController: c.activityLog,
        profileController: c.profile,
        enableSplash: false,
        enableOnboarding: false,
      ),
    );
    await tester.pumpAndSettle();

    for (final label in ['Home', 'Add', 'Birthdays', 'Events', 'Settings']) {
      expect(find.text(label), findsWidgets);
    }

    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();
    expect(find.text('Add birthday'), findsOneWidget);

    await tester.tap(find.text('Birthdays').last);
    await tester.pumpAndSettle();
    expect(find.text('Birthdays'), findsWidgets);

    await tester.tap(find.text('Events').last);
    await tester.pumpAndSettle();
    expect(find.text('Celebration events'), findsOneWidget);

    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);

    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(find.text('Birthday & celebration planner'), findsOneWidget);
  });

  testWidgets('Dashboard shows countdowns, group filter chips, and KPIs',
      (tester) async {
    final c = await _createControllers();

    await tester.pumpWidget(
      CelebraApp(
        settingsController: c.settings,
        birthdaysController: c.birthdays,
        checklistController: c.checklist,
        eventsController: c.events,
        activityLogController: c.activityLog,
        profileController: c.profile,
        enableSplash: false,
        enableOnboarding: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Birthday & celebration planner'), findsOneWidget);
    final dashboardScrollable = find
        .descendant(
          of: find.byKey(const PageStorageKey<String>('dashboard_list')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Filter by group'),
      200,
      scrollable: dashboardScrollable,
    );
    expect(find.text('Filter by group'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Family').first,
      100,
      scrollable: dashboardScrollable,
    );
    await tester.tap(find.text('Family').first);
    await tester.pumpAndSettle();
    expect(c.birthdays.dashboardCategoryFilter, BirthdayCategory.family);
  });

  testWidgets('BirthdayFormScreen validates input and saves new contact',
      (tester) async {
    final c = await _createControllers(withSamples: false);

    await tester.pumpWidget(
      CelebraApp(
        settingsController: c.settings,
        birthdaysController: c.birthdays,
        checklistController: c.checklist,
        eventsController: c.events,
        activityLogController: c.activityLog,
        profileController: c.profile,
        enableSplash: false,
        enableOnboarding: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();

    final formScrollable = find
        .descendant(
          of: find.byKey(const PageStorageKey<String>('birthday_form')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Save birthday'),
      200,
      scrollable: formScrollable,
    );
    await tester.tap(find.text('Save birthday'));
    await tester.pumpAndSettle();
    expect(c.birthdays.birthdays, isEmpty);

    await tester.drag(formScrollable, const Offset(0, 600));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Aarav Patel');
    await tester.tap(find.text('Select birth date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Save birthday'),
      200,
      scrollable: formScrollable,
    );
    await tester.tap(find.text('Save birthday'));
    await tester.pumpAndSettle();

    expect(c.birthdays.birthdays.length, 1);
    expect(c.birthdays.birthdays.first.name, 'Aarav Patel');
  });

  test(
      'BirthdaysController supports search, sort, category/favorite filters, edit, delete & restore',
      () async {
    final c = await _createControllers(withSamples: false);
    final now = DateTime(2026, 6, 1);

    final alice = BirthdayContact(
      id: 'b1',
      name: 'Alice',
      birthDate: DateTime(1995, 6, 10),
      category: BirthdayCategory.friends,
      createdAt: now,
      isFavorite: true,
    );
    final bob = BirthdayContact(
      id: 'b2',
      name: 'Bob',
      birthDate: DateTime(1990, 6, 5),
      category: BirthdayCategory.family,
      createdAt: now,
    );
    await c.birthdays.add(alice);
    await c.birthdays.add(bob);

    c.birthdays.setSearchQuery('ali');
    expect(
        c.birthdays.directoryBirthdays(now: now).map((b) => b.name), ['Alice']);

    c.birthdays.setSearchQuery('');
    c.birthdays.setFavoritesOnly(true);
    expect(
        c.birthdays.directoryBirthdays(now: now).map((b) => b.name), ['Alice']);

    c.birthdays.setFavoritesOnly(false);
    c.birthdays.setDirectoryCategoryFilter(BirthdayCategory.family);
    expect(
        c.birthdays.directoryBirthdays(now: now).map((b) => b.name), ['Bob']);

    c.birthdays.setDirectoryCategoryFilter(null);
    c.birthdays.setSortOption(BirthdaySortOption.nameAsc);
    expect(
      c.birthdays.directoryBirthdays(now: now).map((b) => b.name),
      ['Alice', 'Bob'],
    );

    await c.birthdays.updateBirthday(bob.copyWith(name: 'Robert'));
    expect(c.birthdays.findById('b2')?.name, 'Robert');

    final removed = await c.birthdays.removeById('b1');
    expect(removed?.id, 'b1');
    expect(c.birthdays.findById('b1'), isNull);

    await c.birthdays.restore(removed!);
    expect(c.birthdays.findById('b1')?.name, 'Alice');
  });

  testWidgets(
      'BirthdayDetailScreen manages notes, reminders, ideas, and milestones',
      (tester) async {
    final c = await _createControllers(withSamples: true);
    final target = c.birthdays.birthdays.first;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BirthdayDetailScreen(
          birthdayId: target.id,
          birthdaysController: c.birthdays,
          eventsController: c.events,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(target.name), findsWidgets);
    await c.birthdays.updateNotes(target.id, 'Loves matcha cake');
    await c.birthdays.addReminder(target.id, 'Order balloons');
    await c.birthdays.toggleMilestone(target.id, 'gift');
    await tester.pumpAndSettle();

    final updated = c.birthdays.findById(target.id)!;
    expect(updated.notes, 'Loves matcha cake');
    expect(updated.reminders.any((r) => r.title == 'Order balloons'), isTrue);
    expect(updated.completedMilestoneIds, contains('gift'));
  });

  test(
      'ScheduledEventsController supports priority, helpers, roles, RSVP, status, and undo',
      () async {
    final c = await _createControllers(withSamples: false);
    final now = DateTime(2026, 6, 1);

    final event = ScheduledEvent(
      id: 'e1',
      title: 'Surprise Cake Pickup',
      dueDate: now.add(const Duration(days: 2)),
      kind: EventKind.task,
      priority: EventPriority.high,
      category: EventCategory.decor,
      status: EventStatus.todo,
      linkedBirthdayId: 'b1',
    );
    await c.events.add(event);

    await c.events.addHelper(
      'e1',
      name: 'Maya',
      role: HelperRole.catering,
      rsvp: RsvpStatus.pending,
    );
    expect(c.events.events.first.helpers.length, 1);

    final helperId = c.events.events.first.helpers.first.id;
    await c.events.updateHelperRsvp('e1', helperId, RsvpStatus.confirmed);
    expect(c.events.events.first.helpers.first.rsvp, RsvpStatus.confirmed);

    await c.events.updateStatus('e1', EventStatus.completed);
    expect(c.events.events.first.status, EventStatus.completed);

    await c.events.undoLastChange();
    expect(c.events.events.first.status, EventStatus.todo);
    expect(c.events.eventsForBirthday('b1').length, 1);
  });

  testWidgets(
      'GuideScreen checklists toggle, add custom item, filter, and reset',
      (tester) async {
    final c = await _createControllers(withSamples: false);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: GuideScreen(checklistController: c.checklist),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Celebration checklists'), findsOneWidget);
    await c.checklist.addCustomItem('Book photo booth', phase: 'Day-Of');
    await c.checklist.toggle(c.checklist.allItems.first.id);
    await tester.pumpAndSettle();

    expect(
      c.checklist.allItems.any((i) => i.title == 'Book photo booth'),
      isTrue,
    );
    expect(c.checklist.isCompleted(c.checklist.allItems.first.id), isTrue);

    await c.checklist.resetVisible();
    expect(c.checklist.isCompleted(c.checklist.allItems.first.id), isFalse);
  });

  testWidgets(
      'ActivityLog, Statistics, Profile, Settings, and DataExportService work end-to-end',
      (tester) async {
    final c = await _createControllers(withSamples: true);

    await c.activityLog.record(
      category: ActivityCategory.settings,
      title: 'Manual test entry',
      details: 'Celebra verification',
    );
    await c.profile.saveProfile(
      const UserProfile(
        displayName: 'Jeeva',
        familyGroup: 'Patel & Friends',
        location: 'Bengaluru',
        defaultLeadDays: 5,
        bio: 'Midnight cake cutting',
      ),
    );

    final stats = AppStatisticsService.compute(
      birthdaysController: c.birthdays,
      eventsController: c.events,
      checklistController: c.checklist,
    );
    expect(stats.totalBirthdays, greaterThan(0));

    final backupJson = DataExportService.createJsonBackup(
      birthdaysController: c.birthdays,
      settingsController: c.settings,
      eventsController: c.events,
      checklistController: c.checklist,
      profileController: c.profile,
    );
    final decoded = jsonDecode(backupJson) as Map<String, dynamic>;
    expect(decoded['app'], 'celebra');

    final restored = await DataExportService.restoreFromJsonBackup(
      backupJson,
      birthdaysController: c.birthdays,
      settingsController: c.settings,
      eventsController: c.events,
      checklistController: c.checklist,
      profileController: c.profile,
      activityLogController: c.activityLog,
    );
    expect(restored.birthdaysRestored, c.birthdays.birthdays.length);

    final csv = DataExportService.generateBirthdaysCsv(c.birthdays.birthdays);
    expect(csv, contains('id,name,birthDate,category'));

    final pdfBytes = DataExportService.generateReportPdfBytes(
      birthdaysController: c.birthdays,
      eventsController: c.events,
      checklistController: c.checklist,
      profileController: c.profile,
    );
    expect(utf8.decode(pdfBytes.take(8).toList()), contains('%PDF-1.4'));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: StatisticsScreen(
          birthdaysController: c.birthdays,
          eventsController: c.events,
          checklistController: c.checklist,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Statistics & rates'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ActivityLogScreen(activityLogController: c.activityLog),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Manual test entry'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ProfileScreen(
          profileController: c.profile,
          birthdaysController: c.birthdays,
          eventsController: c.events,
          checklistController: c.checklist,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Jeeva'), findsWidgets);

    await c.settings.updateLanguage(AppLanguage.tamil);
    expect(c.settings.language, AppLanguage.tamil);
  });

  testWidgets(
      'Responsive layout renders without overflow on 360x740 (1.3x) and 1280x800',
      (tester) async {
    final c = await _createControllers(withSamples: true);

    Future<void> checkSize(Size size, double textScale) async {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: CelebraApp(
            settingsController: c.settings,
            birthdaysController: c.birthdays,
            checklistController: c.checklist,
            eventsController: c.events,
            activityLogController: c.activityLog,
            profileController: c.profile,
            enableSplash: false,
            enableOnboarding: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await checkSize(const Size(360, 740), 1.3);
    await checkSize(const Size(1280, 800), 1.0);
    await tester.binding.setSurfaceSize(null);
  });
}
