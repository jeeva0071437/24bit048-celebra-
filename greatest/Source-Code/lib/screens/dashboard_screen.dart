import 'package:material_ui/material_ui.dart';

import '../models/harvest_calculation.dart';
import '../providers/calculations_controller.dart';
import '../providers/checklist_controller.dart';
import '../providers/scheduled_events_controller.dart';
import '../services/seasonal_schedule_service.dart';
import '../utils/formatters.dart';
import '../widgets/calculation_list_tile.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/hero_banner_card.dart';
import '../widgets/kpi_stat_card.dart';
import '../widgets/theme_mode_sheet.dart';
import 'estimate_detail_screen.dart';
import 'events_screen.dart';
import 'statistics_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onCalculate,
    required this.calculationsController,
    this.eventsController,
    this.checklistController,
    this.unitSystem = UnitSystem.metric,
    this.themeMode = ThemeMode.system,
    this.onOpenThemeSettings,
    this.referenceDate,
  });

  final VoidCallback onCalculate;
  final CalculationsController calculationsController;
  final ScheduledEventsController? eventsController;
  final ChecklistController? checklistController;
  final UnitSystem unitSystem;
  final ThemeMode themeMode;
  final VoidCallback? onOpenThemeSettings;
  final DateTime? referenceDate;

  static const List<String> _monthNames = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _formatDate(DateTime date) =>
      '${_monthNames[date.month - 1]} ${date.day}';

  String _formatActivityDate(DateTime createdAt, DateTime reference) {
    final days = DateTime(reference.year, reference.month, reference.day)
        .difference(DateTime(createdAt.year, createdAt.month, createdAt.day))
        .inDays;
    if (days <= 0) {
      return 'Today';
    }
    if (days == 1) {
      return 'Yesterday';
    }
    if (days < 7) {
      return '$days days ago';
    }
    return _formatDate(createdAt);
  }

  void _openDetailPage(
    BuildContext context,
    HarvestCalculation calculation,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EstimateDetailScreen(
          calculationId: calculation.id,
          calculationsController: calculationsController,
          eventsController: eventsController,
          unitSystem: unitSystem,
          onDelete: () => calculationsController.removeById(calculation.id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = colors.brightness == Brightness.dark;
    final heroTextColor = isDark ? colors.onPrimaryContainer : colors.onPrimary;
    final heroSubtleColor = heroTextColor.withValues(alpha: 0.78);
    final now = referenceDate ?? DateTime.now();
    final countdowns = SeasonalScheduleService.upcomingMilestones(now: now);

    return SafeArea(
      child: ListenableBuilder(
        listenable: calculationsController,
        builder: (context, _) {
          final activeFilter = calculationsController.selectedRoofFilter;
          final recent = calculationsController.recentCalculations(limit: 5);
          final filteredCount = calculationsController.filteredCount;
          final totalYield = calculationsController.totalYieldLiters;
          final largestTank = calculationsController.largestTankLiters;
          final avgSupplyDays = calculationsController.averageSupplyDays;
          final avgYield = calculationsController.averageYieldLiters;

          return ListView(
            key: const PageStorageKey<String>('dashboard_list'),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('RainWater', style: theme.textTheme.headlineMedium),
                        const SizedBox(height: 2),
                        Text(
                          'Collection planner',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onOpenThemeSettings != null)
                    IconButton.filledTonal(
                      tooltip:
                          'Theme: ${ThemeModeSheet.labelForThemeMode(themeMode)}',
                      onPressed: onOpenThemeSettings,
                      icon: Icon(ThemeModeSheet.iconForThemeMode(themeMode)),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              HeroBannerCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'READY TO PLAN?',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: heroSubtleColor,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Estimate your rainwater potential',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: heroTextColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: onCalculate,
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            isDark ? colors.primary : colors.onPrimary,
                        foregroundColor:
                            isDark ? colors.onPrimary : colors.primary,
                      ),
                      icon: const Icon(Icons.calculate),
                      label: const Text('Start calculation'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: _SectionHeader(
                      title: 'Maintenance countdowns',
                      subtitle: 'Seasonal rooftop & tank reminders',
                    ),
                  ),
                  if (eventsController != null)
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => EventsScreen(
                              eventsController: eventsController!,
                              calculationsController: calculationsController,
                              unitSystem: unitSystem,
                              referenceDate: referenceDate,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.event_note_outlined, size: 18),
                      label: const Text('Manage'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 132,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: countdowns.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final item = countdowns[index];
                    return SizedBox(
                      width: 210,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    item.icon,
                                    size: 20,
                                    color: colors.primary,
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: item.isUrgent
                                          ? colors.tertiaryContainer
                                          : colors.secondaryContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      item.countdownLabel,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: item.isUrgent
                                            ? colors.onTertiaryContainer
                                            : colors.onSecondaryContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_formatDate(item.dueDate)} • ${item.note}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              _SectionHeader(
                title: 'Filter by roof type',
                subtitle: activeFilter == null
                    ? 'Showing all saved estimates'
                    : 'Filtered to ${activeFilter.label}',
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('All'),
                        selected: activeFilter == null,
                        onSelected: (_) =>
                            calculationsController.setRoofFilter(null),
                      ),
                    ),
                    ...RoofType.values.map(
                      (roofType) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(roofType.label),
                          selected: activeFilter == roofType,
                          onSelected: (_) => calculationsController
                              .setRoofFilter(roofType),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(child: _SectionHeader(title: 'Statistics')),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => StatisticsScreen(
                            calculationsController: calculationsController,
                            eventsController: eventsController,
                            checklistController: checklistController,
                            unitSystem: unitSystem,
                            referenceDate: referenceDate,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.bar_chart_outlined, size: 18),
                    label: const Text('View stats'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.layers_outlined,
                      label: 'Estimates',
                      value: '$filteredCount',
                      subtitle: activeFilter == null
                          ? 'All roof types'
                          : activeFilter.label,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.water_drop_outlined,
                      label: 'Total yield',
                      value: AppFormatters.formatVolume(
                        totalYield,
                        unitSystem,
                      ),
                      subtitle: filteredCount == 0
                          ? 'No data yet'
                          : 'Combined potential',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.storage_outlined,
                      label: 'Largest tank',
                      value: largestTank == 0
                          ? '—'
                          : AppFormatters.formatVolume(
                              largestTank.toDouble(),
                              unitSystem,
                            ),
                      subtitle: 'Recommended tier',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.schedule_outlined,
                      label: avgSupplyDays != null
                          ? 'Avg. supply'
                          : 'Avg. yield',
                      value: avgSupplyDays != null
                          ? '${avgSupplyDays.toStringAsFixed(1)} d'
                          : (filteredCount == 0
                              ? '—'
                              : AppFormatters.formatVolume(
                                  avgYield,
                                  unitSystem,
                                )),
                      subtitle: avgSupplyDays != null
                          ? 'Per estimate'
                          : 'Mean collection',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(child: _SectionHeader(title: 'Recent activity')),
                  if (calculationsController.isEmpty)
                    TextButton.icon(
                      onPressed: () =>
                          calculationsController.loadSampleEstimates(now: now),
                      icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                      label: const Text('Load samples'),
                    )
                  else if (activeFilter != null)
                    TextButton(
                      onPressed: () =>
                          calculationsController.setRoofFilter(null),
                      child: const Text('Clear filter'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (recent.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 28,
                    ),
                    child: Column(
                      children: [
                        EmptyStateView(
                          icon: activeFilter == null
                              ? Icons.inbox_outlined
                              : Icons.filter_alt_off_outlined,
                          message: activeFilter == null
                              ? 'No saved calculations yet.'
                              : 'No ${activeFilter.label} estimates found.',
                        ),
                        const SizedBox(height: 12),
                        if (activeFilter == null)
                          OutlinedButton.icon(
                            onPressed: () => calculationsController
                                .loadSampleEstimates(now: now),
                            icon: const Icon(Icons.dataset_outlined),
                            label: const Text('Load sample estimates'),
                          )
                        else
                          OutlinedButton(
                            onPressed: () =>
                                calculationsController.setRoofFilter(null),
                            child: const Text('Show all roof types'),
                          ),
                      ],
                    ),
                  ),
                )
              else
                ...recent.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: CalculationListTile(
                      title: entry.label,
                      subtitle:
                          '${entry.roofType.label} • ${AppFormatters.formatArea(entry.roofAreaSqMeters, unitSystem)} • ${_formatActivityDate(entry.createdAt, now)}',
                      trailingValue: AppFormatters.formatVolume(
                        entry.harvestableLiters,
                        unitSystem,
                      ),
                      trailingCaption:
                          'Tank ${AppFormatters.formatVolume(entry.recommendedTankLiters.toDouble(), unitSystem)}',
                      isFavorite: entry.isFavorite,
                      onToggleFavorite: () =>
                          calculationsController.toggleFavorite(entry.id),
                      onTap: () => _openDetailPage(context, entry),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  leading: Icon(
                    ThemeModeSheet.iconForThemeMode(themeMode),
                    color: colors.primary,
                  ),
                  title: const Text('Theme mode'),
                  subtitle: Text(
                    'Currently using ${ThemeModeSheet.labelForThemeMode(themeMode)}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: onOpenThemeSettings,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
