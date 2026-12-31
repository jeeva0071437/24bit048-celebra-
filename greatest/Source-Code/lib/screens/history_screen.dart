import 'package:material_ui/material_ui.dart';

import '../models/harvest_calculation.dart';
import '../providers/calculations_controller.dart';
import '../utils/formatters.dart';
import '../widgets/calculation_list_tile.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/theme_mode_sheet.dart';
import 'calculator_screen.dart';
import 'estimate_detail_screen.dart';

/// Searchable directory of saved estimates with sorting and roof category filters.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.calculationsController,
    this.unitSystem = UnitSystem.metric,
    this.themeMode = ThemeMode.system,
    this.onOpenThemeSettings,
  });

  final CalculationsController calculationsController;
  final UnitSystem unitSystem;
  final ThemeMode themeMode;
  final VoidCallback? onOpenThemeSettings;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.calculationsController.searchQuery;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _deleteWithUndo(HarvestCalculation calculation) async {
    final removed =
        await widget.calculationsController.removeById(calculation.id);
    if (removed == null || !mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Removed "${removed.label}"'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => widget.calculationsController.restore(removed),
        ),
      ),
    );
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Clear all saved estimates?'),
          content: const Text(
            'This removes every saved estimate from local storage on this device.',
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
      await widget.calculationsController.clearAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cleared all saved estimates')),
        );
      }
    }
  }

  void _editEstimate(HarvestCalculation calculation) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CalculatorScreen(
          calculationsController: widget.calculationsController,
          editingCalculation: calculation,
          unitSystem: widget.unitSystem,
        ),
      ),
    );
  }

  void _openDetailPage(HarvestCalculation calculation) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EstimateDetailScreen(
          calculationId: calculation.id,
          calculationsController: widget.calculationsController,
          unitSystem: widget.unitSystem,
          onDelete: () => _deleteWithUndo(calculation),
        ),
      ),
    );
  }

  void _clearSearch() {
    _searchController.clear();
    widget.calculationsController.setSearchQuery('');
  }

  void _resetAllFilters() {
    _searchController.clear();
    widget.calculationsController.resetDirectoryFilters();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final controller = widget.calculationsController;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final items = controller.directoryCalculations;
        final activeFilter = controller.directoryRoofFilter;
        final favoritesOnly = controller.favoritesOnly;
        final sortOption = controller.sortOption;
        final hasActiveQueryOrFilter =
            controller.searchQuery.trim().isNotEmpty ||
                activeFilter != null ||
                favoritesOnly;

        return Scaffold(
          appBar: AppBar(
            title: const Text('History'),
            actions: [
              if (!controller.isEmpty)
                IconButton(
                  tooltip: 'Clear all estimates',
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
                    hintText: 'Search by name, roof type, or period...',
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
                            controller.setDirectoryRoofFilter(null),
                      ),
                    ),
                    ...RoofType.values.map(
                      (roofType) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(roofType.label),
                          selected: activeFilter == roofType,
                          onSelected: (_) =>
                              controller.setDirectoryRoofFilter(roofType),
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
                        '${items.length} ${items.length == 1 ? 'estimate' : 'estimates'}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    PopupMenuButton<CalculationSortOption>(
                      tooltip: 'Sort estimates',
                      initialValue: sortOption,
                      onSelected: controller.setSortOption,
                      itemBuilder: (context) => CalculationSortOption.values
                          .map(
                            (option) => PopupMenuItem<CalculationSortOption>(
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
                                    ? Icons.history_outlined
                                    : Icons.search_off_outlined,
                                message: controller.isEmpty
                                    ? 'No saved calculations'
                                    : 'No matching estimates found',
                              ),
                              const SizedBox(height: 16),
                              if (controller.isEmpty)
                                OutlinedButton.icon(
                                  onPressed: controller.loadSampleEstimates,
                                  icon: const Icon(Icons.dataset_outlined),
                                  label: const Text('Load sample estimates'),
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
                        key: const PageStorageKey<String>('history_list'),
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final entry = items[index];
                          return Dismissible(
                            key: ValueKey<String>('history_${entry.id}'),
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
                            child: CalculationListTile(
                              title: entry.label,
                              subtitle:
                                  '${entry.roofType.label} • ${AppFormatters.formatArea(entry.roofAreaSqMeters, widget.unitSystem)} • ${entry.rainfallPeriod.label}',
                              trailingValue: AppFormatters.formatVolume(
                                entry.harvestableLiters,
                                widget.unitSystem,
                              ),
                              trailingCaption:
                                  'Tank ${AppFormatters.formatVolume(entry.recommendedTankLiters.toDouble(), widget.unitSystem)}',
                              isFavorite: entry.isFavorite,
                              onToggleFavorite: () =>
                                  controller.toggleFavorite(entry.id),
                              onEdit: () => _editEstimate(entry),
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
