import 'package:material_ui/material_ui.dart';

import '../models/birthday_contact.dart';
import '../models/scheduled_event.dart';
import '../providers/birthdays_controller.dart';
import '../providers/checklist_controller.dart';
import '../providers/scheduled_events_controller.dart';
import '../services/app_statistics_service.dart';
import '../widgets/kpi_stat_card.dart';

/// Statistics screen showing birthday metrics, milestones, and completion rates.
class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({
    super.key,
    required this.birthdaysController,
    this.eventsController,
    this.checklistController,
    this.referenceDate,
  });

  final BirthdaysController birthdaysController;
  final ScheduledEventsController? eventsController;
  final ChecklistController? checklistController;
  final DateTime? referenceDate;

  String _percent(double value) => '${(value * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final listenables = <Listenable>[
      birthdaysController,
      ?eventsController,
      ?checklistController,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Statistics & rates')),
      body: ListenableBuilder(
        listenable: Listenable.merge(listenables),
        builder: (context, _) {
          final stats = AppStatisticsService.compute(
            birthdaysController: birthdaysController,
            eventsController: eventsController,
            checklistController: checklistController,
            now: referenceDate,
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.cake_outlined,
                      label: 'Birthdays',
                      value: '${stats.totalBirthdays}',
                      subtitle: '${stats.favoriteBirthdays} favourited',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.calendar_month_outlined,
                      label: 'Next 30 days',
                      value: '${stats.upcomingWithin30Days}',
                      subtitle: '${stats.birthdaysThisMonth} this month',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.flag_outlined,
                      label: 'Milestones',
                      value:
                          '${stats.milestonesCompleted}/${stats.milestonesCount}',
                      subtitle:
                          '${_percent(stats.milestoneCompletionRate)} complete',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.task_alt_outlined,
                      label: 'Task rate',
                      value: _percent(stats.taskCompletionRate),
                      subtitle:
                          '${stats.tasksCompleted}/${stats.tasksCount} done',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Completion rates',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _RateRow(
                        label: 'Celebration tasks',
                        countText:
                            '${stats.tasksCompleted} / ${stats.tasksCount}',
                        value: stats.taskCompletionRate,
                      ),
                      const SizedBox(height: 14),
                      _RateRow(
                        label: 'Event milestones',
                        countText:
                            '${stats.milestonesCompleted} / ${stats.milestonesCount}',
                        value: stats.milestoneCompletionRate,
                      ),
                      const SizedBox(height: 14),
                      _RateRow(
                        label: 'Birthday prep milestones',
                        countText:
                            '${stats.birthdayMilestonesDone} / ${stats.birthdayMilestonesTotal}',
                        value: stats.birthdayMilestoneRate,
                      ),
                      const SizedBox(height: 14),
                      _RateRow(
                        label: 'Celebration checklist',
                        countText:
                            '${stats.checklistCompleted} / ${stats.checklistTotal}',
                        value: stats.checklistCompletionRate,
                      ),
                      if (stats.totalHelpers > 0) ...[
                        const SizedBox(height: 14),
                        _RateRow(
                          label: 'Helper RSVP confirmed',
                          countText:
                              '${stats.confirmedHelpers} / ${stats.totalHelpers}',
                          value: stats.rsvpConfirmationRate,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Schedule health & status',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _MiniMetric(
                              label: 'Overdue',
                              value: '${stats.overdueEvents}',
                              color: colors.errorContainer,
                              onColor: colors.onErrorContainer,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _MiniMetric(
                              label: 'Due soon (7d)',
                              value: '${stats.dueSoonEvents}',
                              color: colors.tertiaryContainer,
                              onColor: colors.onTertiaryContainer,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ...EventStatus.values.map((status) {
                        final count = stats.statusCounts[status] ?? 0;
                        final ratio = stats.totalEvents == 0
                            ? 0.0
                            : count / stats.totalEvents;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _RateRow(
                            label: status.label,
                            countText: '$count',
                            value: ratio,
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Birthdays by group',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: BirthdayCategory.values.map((category) {
                      final count = stats.categoryBreakdown[category] ?? 0;
                      final ratio = stats.totalBirthdays == 0
                          ? 0.0
                          : count / stats.totalBirthdays;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _RateRow(
                          label: category.label,
                          countText: '$count',
                          value: ratio,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RateRow extends StatelessWidget {
  const _RateRow({
    required this.label,
    required this.countText,
    required this.value,
  });

  final String label;
  final String countText;
  final double value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pct = (value * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '$countText ($pct%)',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
    required this.color,
    required this.onColor,
  });

  final String label;
  final String value;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              color: onColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(color: onColor),
          ),
        ],
      ),
    );
  }
}
