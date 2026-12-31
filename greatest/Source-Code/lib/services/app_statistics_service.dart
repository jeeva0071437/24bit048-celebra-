import '../models/harvest_calculation.dart';
import '../models/scheduled_event.dart';
import '../providers/calculations_controller.dart';
import '../providers/checklist_controller.dart';
import '../providers/scheduled_events_controller.dart';

/// Immutable snapshot of estimates, milestones, tasks, and completion rates.
class AppStatisticsSnapshot {
  const AppStatisticsSnapshot({
    required this.totalEstimates,
    required this.favoriteEstimates,
    required this.totalYieldLiters,
    required this.averageYieldLiters,
    required this.largestTankLiters,
    required this.estimateMilestonesDone,
    required this.estimateMilestonesTotal,
    required this.roofBreakdown,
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

  final int totalEstimates;
  final int favoriteEstimates;
  final double totalYieldLiters;
  final double averageYieldLiters;
  final int largestTankLiters;
  final int estimateMilestonesDone;
  final int estimateMilestonesTotal;
  final Map<RoofType, int> roofBreakdown;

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

  double get estimateMilestoneRate => estimateMilestonesTotal == 0
      ? 0
      : estimateMilestonesDone / estimateMilestonesTotal;

  double get checklistCompletionRate =>
      checklistTotal == 0 ? 0 : checklistCompleted / checklistTotal;

  double get rsvpConfirmationRate =>
      totalHelpers == 0 ? 0 : confirmedHelpers / totalHelpers;

  double get overallEventCompletionRate =>
      totalEvents == 0 ? 0 : (tasksCompleted + milestonesCompleted) / totalEvents;
}

/// Computes aggregate statistics and completion rates purely from local state.
abstract final class AppStatisticsService {
  static const int milestonesPerEstimate = 4;

  static AppStatisticsSnapshot compute({
    required CalculationsController calculationsController,
    ScheduledEventsController? eventsController,
    ChecklistController? checklistController,
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final calcs = calculationsController.calculations;
    final roofBreakdown = <RoofType, int>{
      for (final type in RoofType.values) type: 0,
    };

    var totalYield = 0.0;
    var largestTank = 0;
    var favoriteCount = 0;
    var estimateMilestonesDone = 0;

    for (final calc in calcs) {
      totalYield += calc.harvestableLiters;
      if (calc.recommendedTankLiters > largestTank) {
        largestTank = calc.recommendedTankLiters;
      }
      if (calc.isFavorite) {
        favoriteCount++;
      }
      estimateMilestonesDone += calc.completedMilestoneIds.length;
      roofBreakdown[calc.roofType] = (roofBreakdown[calc.roofType] ?? 0) + 1;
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
      totalEstimates: calcs.length,
      favoriteEstimates: favoriteCount,
      totalYieldLiters: totalYield,
      averageYieldLiters: calcs.isEmpty ? 0 : totalYield / calcs.length,
      largestTankLiters: largestTank,
      estimateMilestonesDone: estimateMilestonesDone,
      estimateMilestonesTotal: calcs.length * milestonesPerEstimate,
      roofBreakdown: roofBreakdown,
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
