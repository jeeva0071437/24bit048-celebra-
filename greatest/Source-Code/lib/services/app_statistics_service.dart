import '../models/birthday_contact.dart';
import '../models/scheduled_event.dart';
import '../providers/birthdays_controller.dart';
import '../providers/checklist_controller.dart';
import '../providers/scheduled_events_controller.dart';

/// Immutable snapshot of birthday, milestone, task, and completion statistics.
class AppStatisticsSnapshot {
  const AppStatisticsSnapshot({
    required this.totalBirthdays,
    required this.favoriteBirthdays,
    required this.birthdaysThisMonth,
    required this.upcomingWithin30Days,
    required this.birthdayMilestonesDone,
    required this.birthdayMilestonesTotal,
    required this.categoryBreakdown,
    required this.totalEvents,
    required this.tasksCount,
    required this.tasksCompleted,
    required this.milestonesCount,
    required this.milestonesCompleted,
    required this.overdueEvents,
    required this.dueSoonEvents,
    required this.statusCounts,
    required this.totalHelpers,
    required this.confirmedHelpers,
    required this.checklistCompleted,
    required this.checklistTotal,
  });

  final int totalBirthdays;
  final int favoriteBirthdays;
  final int birthdaysThisMonth;
  final int upcomingWithin30Days;
  final int birthdayMilestonesDone;
  final int birthdayMilestonesTotal;
  final Map<BirthdayCategory, int> categoryBreakdown;

  final int totalEvents;
  final int tasksCount;
  final int tasksCompleted;
  final int milestonesCount;
  final int milestonesCompleted;
  final int overdueEvents;
  final int dueSoonEvents;
  final Map<EventStatus, int> statusCounts;

  final int totalHelpers;
  final int confirmedHelpers;

  final int checklistCompleted;
  final int checklistTotal;

  double get taskCompletionRate =>
      tasksCount == 0 ? 0 : tasksCompleted / tasksCount;

  double get milestoneCompletionRate =>
      milestonesCount == 0 ? 0 : milestonesCompleted / milestonesCount;

  double get birthdayMilestoneRate => birthdayMilestonesTotal == 0
      ? 0
      : birthdayMilestonesDone / birthdayMilestonesTotal;

  double get checklistCompletionRate =>
      checklistTotal == 0 ? 0 : checklistCompleted / checklistTotal;

  double get rsvpConfirmationRate =>
      totalHelpers == 0 ? 0 : confirmedHelpers / totalHelpers;

  double get overallEventCompletionRate =>
      totalEvents == 0 ? 0 : (tasksCompleted + milestonesCompleted) / totalEvents;
}

/// Computes aggregate Celebra statistics and completion rates locally.
abstract final class AppStatisticsService {
  static const int milestonesPerBirthday = 4;

  static AppStatisticsSnapshot compute({
    required BirthdaysController birthdaysController,
    ScheduledEventsController? eventsController,
    ChecklistController? checklistController,
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final birthdays = birthdaysController.birthdays;
    final categoryBreakdown = <BirthdayCategory, int>{
      for (final cat in BirthdayCategory.values) cat: 0,
    };

    var favoriteCount = 0;
    var thisMonth = 0;
    var upcoming30 = 0;
    var birthdayMilestonesDone = 0;

    for (final b in birthdays) {
      if (b.isFavorite) {
        favoriteCount++;
      }
      if (b.birthDate.month == reference.month) {
        thisMonth++;
      }
      if (b.daysUntilNextBirthday(reference) <= 30) {
        upcoming30++;
      }
      birthdayMilestonesDone += b.completedMilestoneIds.length;
      categoryBreakdown[b.category] =
          (categoryBreakdown[b.category] ?? 0) + 1;
    }

    final events = eventsController?.events ?? const <ScheduledEvent>[];
    final statusCounts = <EventStatus, int>{
      for (final status in EventStatus.values) status: 0,
    };

    var tasksCount = 0;
    var tasksCompleted = 0;
    var milestonesCount = 0;
    var milestonesCompleted = 0;
    var overdueEvents = 0;
    var dueSoonEvents = 0;
    var totalHelpers = 0;
    var confirmedHelpers = 0;

    for (final event in events) {
      statusCounts[event.status] = (statusCounts[event.status] ?? 0) + 1;
      if (event.kind == EventKind.milestone) {
        milestonesCount++;
        if (event.isDone) {
          milestonesCompleted++;
        }
      } else {
        tasksCount++;
        if (event.isDone) {
          tasksCompleted++;
        }
      }
      if (event.isOverdue(reference)) {
        overdueEvents++;
      } else if (event.isDueSoon(reference)) {
        dueSoonEvents++;
      }
      totalHelpers += event.helpers.length;
      confirmedHelpers += event.confirmedHelperCount;
    }

    final allChecklist = checklistController?.allItems ?? const [];
    final checklistCompleted = checklistController == null
        ? 0
        : allChecklist
            .where((item) => checklistController.isCompleted(item.id))
            .length;

    return AppStatisticsSnapshot(
      totalBirthdays: birthdays.length,
      favoriteBirthdays: favoriteCount,
      birthdaysThisMonth: thisMonth,
      upcomingWithin30Days: upcoming30,
      birthdayMilestonesDone: birthdayMilestonesDone,
      birthdayMilestonesTotal: birthdays.length * milestonesPerBirthday,
      categoryBreakdown: categoryBreakdown,
      totalEvents: events.length,
      tasksCount: tasksCount,
      tasksCompleted: tasksCompleted,
      milestonesCount: milestonesCount,
      milestonesCompleted: milestonesCompleted,
      overdueEvents: overdueEvents,
      dueSoonEvents: dueSoonEvents,
      statusCounts: statusCounts,
      totalHelpers: totalHelpers,
      confirmedHelpers: confirmedHelpers,
      checklistCompleted: checklistCompleted,
      checklistTotal: allChecklist.length,
    );
  }
}
