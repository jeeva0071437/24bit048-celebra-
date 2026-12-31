import 'package:material_ui/material_ui.dart';

import '../models/birthday_contact.dart';
import '../providers/birthdays_controller.dart';
import '../providers/scheduled_events_controller.dart';
import '../utils/formatters.dart';
import '../widgets/birthday_list_tile.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/theme_mode_sheet.dart';
import 'birthday_detail_screen.dart';
import 'birthday_form_screen.dart';

/// Searchable birthday directory with sorting, category & favourite filters, edit, and delete.
class BirthdayDirectoryScreen extends StatefulWidget {
  const BirthdayDirectoryScreen({
    super.key,
    required this.birthdaysController,
    this.eventsController,
    this.themeMode = ThemeMode.system,
    this.onOpenThemeSettings,
    this.referenceDate,
  });

  final BirthdaysController birthdaysController;
  final ScheduledEventsController? eventsController;
  final ThemeMode themeMode;
  final VoidCallback? onOpenThemeSettings;
  final DateTime? referenceDate;

  @override
  State<BirthdayDirectoryScreen> createState() =>
      _BirthdayDirectoryScreenState();
}

class _BirthdayDirectoryScreenState extends State<BirthdayDirectoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.birthdaysController.searchQuery;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _deleteWithUndo(BirthdayContact birthday) async {
    final removed =
        await widget.birthdaysController.removeById(birthday.id);
    if (removed == null || !mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Removed "${removed.name}"'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => widget.birthdaysController.restore(removed),
        ),
      ),
    );
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Clear all saved birthdays?'),
          content: const Text(
            'This removes every saved birthday from local storage on this device.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Clear all'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await widget.birthdaysController.clearAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cleared all saved birthdays')),
        );
      }
    }
  }

  void _editBirthday(BirthdayContact birthday) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BirthdayFormScreen(
          birthdaysController: widget.birthdaysController,
          editingBirthday: birthday,
          referenceDate: widget.referenceDate,
        ),
      ),
    );
  }

  void _openDetailPage(BirthdayContact birthday) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BirthdayDetailScreen(
          birthdayId: birthday.id,
          birthdaysController: widget.birthdaysController,
          eventsController: widget.eventsController,
          onDelete: () => _deleteWithUndo(birthday),
          referenceDate: widget.referenceDate,
        ),
      ),
    );
  }

  void _clearSearch() {
    _searchController.clear();
    widget.birthdaysController.setSearchQuery('');
  }

  void _resetAllFilters() {
    _searchController.clear();
    widget.birthdaysController.resetDirectoryFilters();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final controller = widget.birthdaysController;
    final now = widget.referenceDate ?? DateTime.now();

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final items = controller.directoryBirthdays(now: now);
        final activeFilter = controller.directoryCategoryFilter;
        final favoritesOnly = controller.favoritesOnly;
        final sortOption = controller.sortOption;
        final hasActiveQueryOrFilter =
            controller.searchQuery.trim().isNotEmpty ||
                activeFilter != null ||
                favoritesOnly;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Birthdays'),
            actions: [
              if (!controller.isEmpty)
                IconButton(
                  tooltip: 'Clear all birthdays',
                  onPressed: _confirmClearAll,
                  icon: const Icon(Icons.delete_sweep_outlined),
                ),
              if (widget.onOpenThemeSettings != null)
                IconButton(
                  tooltip:
                      'Theme: ${ThemeModeSheet.labelForThemeMode(widget.themeMode)}',
                  onPressed: widget.onOpenThemeSettings,
                  icon: Icon(
                    ThemeModeSheet.iconForThemeMode(widget.themeMode),
                  ),
                ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                child: TextField(
                  controller: _searchController,
                  onChanged: controller.setSearchQuery,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search by name, group, or gift idea...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: controller.searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: _clearSearch,
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        avatar: Icon(
                          favoritesOnly
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 18,
                        ),
                        label: const Text('Favourites'),
                        selected: favoritesOnly,
                        onSelected: controller.setFavoritesOnly,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('All'),
                        selected: activeFilter == null,
                        onSelected: (_) =>
                            controller.setDirectoryCategoryFilter(null),
                      ),
                    ),
                    ...BirthdayCategory.values.map(
                      (category) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(category.label),
                          selected: activeFilter == category,
                          onSelected: (_) =>
                              controller.setDirectoryCategoryFilter(category),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${items.length} ${items.length == 1 ? 'birthday' : 'birthdays'}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    PopupMenuButton<BirthdaySortOption>(
                      tooltip: 'Sort birthdays',
                      initialValue: sortOption,
                      onSelected: controller.setSortOption,
                      itemBuilder: (context) => BirthdaySortOption.values
                          .map(
                            (option) => PopupMenuItem<BirthdaySortOption>(
                              value: option,
                              child: Row(
                                children: [
                                  Icon(
                                    option == sortOption
                                        ? Icons.check
                                        : Icons.sort,
                                    size: 18,
                                    color: option == sortOption
                                        ? colors.primary
                                        : colors.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(option.label),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.sort, size: 18, color: colors.primary),
                            const SizedBox(width: 6),
                            Text(
                              sortOption.label,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: colors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              EmptyStateView(
                                icon: controller.isEmpty
                                    ? Icons.cake_outlined
                                    : Icons.search_off_outlined,
                                message: controller.isEmpty
                                    ? 'No saved birthdays'
                                    : 'No matching birthdays found',
                              ),
                              const SizedBox(height: 16),
                              if (controller.isEmpty)
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      controller.loadSampleBirthdays(now: now),
                                  icon: const Icon(Icons.dataset_outlined),
                                  label: const Text('Load sample birthdays'),
                                )
                              else if (hasActiveQueryOrFilter)
                                OutlinedButton(
                                  onPressed: _resetAllFilters,
                                  child: const Text('Reset filters'),
                                ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        key: const PageStorageKey<String>('birthdays_list'),
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final entry = items[index];
                          return Dismissible(
                            key: ValueKey<String>('bday_${entry.id}'),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: colors.errorContainer,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Icon(
                                Icons.delete_outline,
                                color: colors.onErrorContainer,
                              ),
                            ),
                            onDismissed: (_) => _deleteWithUndo(entry),
                            child: BirthdayListTile(
                              initials: entry.initials,
                              name: entry.name,
                              subtitle:
                                  '${entry.category.label} • ${AppFormatters.formatShortDate(entry.nextBirthdayDate(now))}',
                              countdownText: entry.countdownLabel(now),
                              turningAgeText: 'Turning ${entry.turningAge(now)}',
                              isFavorite: entry.isFavorite,
                              onToggleFavorite: () =>
                                  controller.toggleFavorite(entry.id),
                              onEdit: () => _editBirthday(entry),
                              onDelete: () => _deleteWithUndo(entry),
                              onTap: () => _openDetailPage(entry),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
