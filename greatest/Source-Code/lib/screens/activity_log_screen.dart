import 'package:material_ui/material_ui.dart';

import '../models/activity_log_entry.dart';
import '../providers/activity_log_controller.dart';
import '../widgets/empty_state_view.dart';

/// Offline timestamped activity log viewer with category filtering.
class ActivityLogScreen extends StatelessWidget {
  const ActivityLogScreen({
    super.key,
    required this.activityLogController,
  });

  final ActivityLogController activityLogController;

  Future<void> _confirmClear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Clear activity log?'),
          content: const Text(
            'This removes all locally recorded activity history from this device.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Clear log'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await activityLogController.clearAll();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Activity log cleared')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: activityLogController,
      builder: (context, _) {
        final items = activityLogController.filteredEntries;
        final selected = activityLogController.selectedCategory;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Activity log'),
            actions: [
              if (!activityLogController.isEmpty)
                IconButton(
                  tooltip: 'Clear log',
                  onPressed: () => _confirmClear(context),
                  icon: const Icon(Icons.delete_sweep_outlined),
                ),
            ],
          ),
          body: Column(
            children: [
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('All'),
                        selected: selected == null,
                        onSelected: (_) =>
                            activityLogController.setCategory(null),
                      ),
                    ),
                    ...ActivityCategory.values.map(
                      (category) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(category.label),
                          selected: selected == category,
                          onSelected: (_) =>
                              activityLogController.setCategory(category),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              const Divider(height: 1),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: EmptyStateView(
                            icon: Icons.history_toggle_off_outlined,
                            message: activityLogController.isEmpty
                                ? 'No activity recorded yet.'
                                : 'No ${selected?.label.toLowerCase()} activity yet.',
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final entry = items[index];
                          return Card(
                            child: ListTile(
                              leading: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: colors.secondaryContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  entry.category.icon,
                                  color: colors.onSecondaryContainer,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                entry.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (entry.details.isNotEmpty)
                                    Text(
                                      entry.details,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${entry.category.label} • ${entry.formattedTimestamp()}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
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
