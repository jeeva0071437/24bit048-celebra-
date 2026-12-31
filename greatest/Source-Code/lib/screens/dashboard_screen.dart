import 'package:material_ui/material_ui.dart';

import '../models/birthday_contact.dart';
import '../providers/birthdays_controller.dart';
import '../providers/checklist_controller.dart';
import '../providers/scheduled_events_controller.dart';
import '../utils/formatters.dart';
import '../widgets/birthday_list_tile.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/hero_banner_card.dart';
import '../widgets/kpi_stat_card.dart';
import '../widgets/theme_mode_sheet.dart';
import 'birthday_detail_screen.dart';
import 'events_screen.dart';
import 'guide_screen.dart';
import 'statistics_screen.dart';

/// Celebra Home dashboard with birthday countdowns, filters, stats, and recent activity.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onAddBirthday,
    required this.birthdaysController,
    this.eventsController,
    this.checklistController,
    this.themeMode = ThemeMode.system,
    this.onOpenThemeSettings,
    this.referenceDate,
  });

  final VoidCallback onAddBirthday;
  final BirthdaysController birthdaysController;
  final ScheduledEventsController? eventsController;
  final ChecklistController? checklistController;
  final ThemeMode themeMode;
  final VoidCallback? onOpenThemeSettings;
  final DateTime? referenceDate;

  void _openDetailPage(BuildContext context, BirthdayContact birthday) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BirthdayDetailScreen(
          birthdayId: birthday.id,
          birthdaysController: birthdaysController,
          eventsController: eventsController,
          onDelete: () => birthdaysController.removeById(birthday.id),
          referenceDate: referenceDate,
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

    return SafeArea(
      child: ListenableBuilder(
        listenable: birthdaysController,
        builder: (context, _) {
          final activeFilter = birthdaysController.dashboardCategoryFilter;
          final upcoming = birthdaysController.upcomingBirthdays(
            now: now,
            limit: 5,
          );
          final filteredCount = birthdaysController.filteredCount(now: now);
          final thisMonth = birthdaysController.thisMonthCount(now: now);
          final dueSoon = birthdaysController.dueSoonCount(now: now);
          final favorites = birthdaysController.favoritesCount(now: now);
          final nextBirthday = upcoming.isNotEmpty ? upcoming.first : null;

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
                        Text('Celebra', style: theme.textTheme.headlineMedium),
                        const SizedBox(height: 2),
                        Text(
                          'Birthday & celebration planner',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (checklistController != null)
                    IconButton.filledTonal(
                      tooltip: 'Celebration checklists',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => GuideScreen(
                              checklistController: checklistController!,
                              themeMode: themeMode,
                              onOpenThemeSettings: onOpenThemeSettings,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.checklist_outlined),
                    ),
                  if (onOpenThemeSettings != null) ...[
                    const SizedBox(width: 6),
                    IconButton.filledTonal(
                      tooltip:
                          'Theme: ${ThemeModeSheet.labelForThemeMode(themeMode)}',
                      onPressed: onOpenThemeSettings,
                      icon: Icon(ThemeModeSheet.iconForThemeMode(themeMode)),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              HeroBannerCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nextBirthday == null
                          ? 'READY TO CELEBRATE?'
                          : 'NEXT CELEBRATION',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: heroSubtleColor,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      nextBirthday == null
                          ? 'Track birthdays, gifts & milestones'
                          : '${nextBirthday.name} • ${nextBirthday.countdownLabel(now)}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: heroTextColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (nextBirthday != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Turning ${nextBirthday.turningAge(now)} on ${AppFormatters.formatShortDate(nextBirthday.nextBirthdayDate(now))}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: heroSubtleColor,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: onAddBirthday,
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            isDark ? colors.primary : colors.onPrimary,
                        foregroundColor:
                            isDark ? colors.onPrimary : colors.primary,
                      ),
                      icon: const Icon(Icons.cake_outlined),
                      label: const Text('Add birthday'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: _SectionHeader(
                      title: 'Birthday countdowns',
                      subtitle: 'Upcoming celebrations in order',
                    ),
                  ),
                  if (eventsController != null)
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => EventsScreen(
                              eventsController: eventsController!,
                              birthdaysController: birthdaysController,
                              referenceDate: referenceDate,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.event_note_outlined, size: 18),
                      label: const Text('Events'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (upcoming.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        EmptyStateView(
                          icon: Icons.cake_outlined,
                          message: birthdaysController.isEmpty
                              ? 'No birthdays saved yet.'
                              : 'No ${activeFilter?.label} birthdays found.',
                        ),
                        const SizedBox(height: 12),
                        if (birthdaysController.isEmpty)
                          OutlinedButton.icon(
                            onPressed: () =>
                                birthdaysController.loadSampleBirthdays(now: now),
                            icon: const Icon(Icons.dataset_outlined),
                            label: const Text('Load sample birthdays'),
                          )
                        else
                          OutlinedButton(
                            onPressed: () => birthdaysController
                                .setDashboardCategoryFilter(null),
                            child: const Text('Show all categories'),
                          ),
                      ],
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 142,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: upcoming.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final item = upcoming[index];
                      final urgent = item.isDueSoon(now, withinDays: 7);
                      return SizedBox(
                        width: 210,
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _openDetailPage(context, item),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundColor:
                                            colors.primaryContainer,
                                        foregroundColor:
                                            colors.onPrimaryContainer,
                                        child: Text(
                                          item.initials,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: urgent
                                              ? colors.tertiaryContainer
                                              : colors.secondaryContainer,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          item.countdownLabel(now),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: urgent
                                                ? colors.onTertiaryContainer
                                                : colors.onSecondaryContainer,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Spacer(),
                                  Text(
                                    item.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${AppFormatters.formatShortDate(item.nextBirthdayDate(now))} • Turning ${item.turningAge(now)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 24),
              _SectionHeader(
                title: 'Filter by group',
                subtitle: activeFilter == null
                    ? 'Showing all saved birthdays'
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
                        onSelected: (_) => birthdaysController
                            .setDashboardCategoryFilter(null),
                      ),
                    ),
                    ...BirthdayCategory.values.map(
                      (category) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(category.label),
                          selected: activeFilter == category,
                          onSelected: (_) => birthdaysController
                              .setDashboardCategoryFilter(category),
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
                            birthdaysController: birthdaysController,
                            eventsController: eventsController,
                            checklistController: checklistController,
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
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.people_outline,
                      label: 'Birthdays',
                      value: '$filteredCount',
                      subtitle: activeFilter == null
                          ? 'All groups'
                          : activeFilter.label,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.calendar_month_outlined,
                      label: 'This month',
                      value: '$thisMonth',
                      subtitle: 'Celebrations',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.notifications_active_outlined,
                      label: 'Next 14 days',
                      value: '$dueSoon',
                      subtitle: 'Coming up soon',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.star_outline_rounded,
                      label: 'Favourites',
                      value: '$favorites',
                      subtitle: 'Starred contacts',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(child: _SectionHeader(title: 'Recent activity')),
                  if (birthdaysController.isEmpty)
                    TextButton.icon(
                      onPressed: () =>
                          birthdaysController.loadSampleBirthdays(now: now),
                      icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                      label: const Text('Load samples'),
                    )
                  else if (activeFilter != null)
                    TextButton(
                      onPressed: () =>
                          birthdaysController.setDashboardCategoryFilter(null),
                      child: const Text('Clear filter'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (upcoming.isNotEmpty)
                ...upcoming.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: BirthdayListTile(
                      initials: entry.initials,
                      name: entry.name,
                      subtitle:
                          '${entry.category.label} • ${AppFormatters.formatShortDate(entry.nextBirthdayDate(now))}',
                      countdownText: entry.countdownLabel(now),
                      turningAgeText: 'Turning ${entry.turningAge(now)}',
                      isFavorite: entry.isFavorite,
                      onToggleFavorite: () =>
                          birthdaysController.toggleFavorite(entry.id),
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
