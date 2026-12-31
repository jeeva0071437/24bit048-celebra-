import 'package:material_ui/material_ui.dart';

import '../providers/checklist_controller.dart';
import '../services/guide_content_service.dart';
import '../widgets/theme_mode_sheet.dart';

/// Water harvesting guide and reusable seasonal maintenance checklists.
class GuideScreen extends StatefulWidget {
  const GuideScreen({
    super.key,
    required this.checklistController,
    this.themeMode = ThemeMode.system,
    this.onOpenThemeSettings,
  });

  final ChecklistController checklistController;
  final ThemeMode themeMode;
  final VoidCallback? onOpenThemeSettings;

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  final TextEditingController _itemController = TextEditingController();

  @override
  void dispose() {
    _itemController.dispose();
    super.dispose();
  }

  Future<void> _addCustomItem() async {
    final text = _itemController.text.trim();
    if (text.isEmpty) {
      return;
    }
    await widget.checklistController.addCustomItem(text);
    _itemController.clear();
  }

  Future<void> _resetVisibleChecklist() async {
    await widget.checklistController.resetVisible();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Checklist reset for next cycle')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final controller = widget.checklistController;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Water guide'),
        actions: [
          if (widget.onOpenThemeSettings != null)
            IconButton(
              tooltip:
                  'Theme: ${ThemeModeSheet.labelForThemeMode(widget.themeMode)}',
              onPressed: widget.onOpenThemeSettings,
              icon: Icon(ThemeModeSheet.iconForThemeMode(widget.themeMode)),
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final visibleItems = controller.visibleItems;
          final completed = controller.completedVisibleCount;
          final total = controller.totalVisibleCount;
          final progress = total == 0 ? 0.0 : completed / total;
          final selectedSeason = controller.selectedSeason;

          return ListView(
            key: const PageStorageKey<String>('guide_list'),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Reusable checklists',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$completed / $total completed',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: completed > 0 ? _resetVisibleChecklist : null,
                    icon: const Icon(Icons.restart_alt, size: 18),
                    label: const Text('Reset checklist'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Semantics(
                label: 'Checklist progress: $completed of $total completed',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(value: progress, minHeight: 6),
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('All'),
                        selected: selectedSeason == null,
                        onSelected: (_) => controller.setSeason(null),
                      ),
                    ),
                    ...GuideContentService.checklistSeasons.map(
                      (season) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(season),
                          selected: selectedSeason == season,
                          onSelected: (_) => controller.setSeason(season),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _itemController,
                              onSubmitted: (_) => _addCustomItem(),
                              decoration: const InputDecoration(
                                hintText: 'Add a reusable checklist item...',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            tooltip: 'Add checklist item',
                            onPressed: _addCustomItem,
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...visibleItems.map(
                        (item) {
                          final isDone = controller.isCompleted(item.id);
                          final isCustom = controller.isCustom(item.id);
                          return CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: isDone,
                            onChanged: (_) => controller.toggle(item.id),
                            title: Text(
                              item.title,
                              style: isDone
                                  ? TextStyle(
                                      decoration: TextDecoration.lineThrough,
                                      color: colors.onSurfaceVariant,
                                    )
                                  : null,
                            ),
                            subtitle: Text('${item.season} • ${item.description}'),
                            secondary: isCustom
                                ? IconButton(
                                    tooltip: 'Remove item',
                                    onPressed: () =>
                                        controller.removeCustomItem(item.id),
                                    icon: const Icon(Icons.close, size: 18),
                                  )
                                : null,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Harvesting tips',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              ...GuideContentService.topics.map(
                (topic) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          topic.icon,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                      title: Text(
                        topic.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(topic.summary),
                      childrenPadding:
                          const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: topic.steps
                          .map(
                            (step) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.check_circle_outline,
                                    size: 18,
                                    color: colors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(step)),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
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
