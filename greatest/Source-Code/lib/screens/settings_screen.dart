import 'package:material_ui/material_ui.dart';

import '../models/harvest_calculation.dart';
import '../providers/activity_log_controller.dart';
import '../providers/calculations_controller.dart';
import '../providers/checklist_controller.dart';
import '../providers/profile_controller.dart';
import '../providers/scheduled_events_controller.dart';
import '../providers/settings_controller.dart';
import 'activity_log_screen.dart';
import 'profile_screen.dart';

/// Persistent 5th tab screen for appearance, units, onboarding, and local data.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settingsController,
    required this.calculationsController,
    this.profileController,
    this.eventsController,
    this.checklistController,
    this.activityLogController,
    this.onReplayOnboarding,
  });

  final SettingsController settingsController;
  final CalculationsController calculationsController;
  final ProfileController? profileController;
  final ScheduledEventsController? eventsController;
  final ChecklistController? checklistController;
  final ActivityLogController? activityLogController;
  final VoidCallback? onReplayOnboarding;

  Future<void> _confirmClearAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Clear saved estimates?'),
          content: const Text(
            'This permanently removes all locally stored rainwater calculations from this device.',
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
      await calculationsController.clearAll();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cleared all saved estimates')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: Listenable.merge(
          <Listenable>[
            settingsController,
            calculationsController,
            ?profileController,
          ],
        ),
        builder: (context, _) {
          final themeMode = settingsController.themeMode;
          final unitSystem = settingsController.unitSystem;
          final savedCount = calculationsController.calculations.length;

          return ListView(
            key: const PageStorageKey<String>('settings_list'),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              if (profileController != null) ...[
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: colors.primaryContainer,
                      foregroundColor: colors.onPrimaryContainer,
                      child: Text(profileController!.profile.initials),
                    ),
                    title: Text(
                      profileController!.profile.displayName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text('Local profile & personal stats'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ProfileScreen(
                            profileController: profileController!,
                            calculationsController: calculationsController,
                            eventsController: eventsController,
                            checklistController: checklistController,
                            unitSystem: unitSystem,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],
              Text(
                'Appearance',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.system,
                              icon: Icon(Icons.brightness_auto_outlined),
                              label: Text('System'),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_outlined),
                              label: Text('Light'),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_outlined),
                              label: Text('Dark'),
                            ),
                          ],
                          selected: <ThemeMode>{themeMode},
                          onSelectionChanged: (selection) {
                            if (selection.isNotEmpty) {
                              settingsController
                                  .updateThemeMode(selection.first);
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Matches Material 3 light/dark palettes across all five tabs.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Measurement units',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<UnitSystem>(
                      segments: const [
                        ButtonSegment<UnitSystem>(
                          value: UnitSystem.metric,
                          label: Text('Metric (m², mm, L)'),
                        ),
                        ButtonSegment<UnitSystem>(
                          value: UnitSystem.imperial,
                          label: Text('Imperial (ft², in, gal)'),
                        ),
                      ],
                      selected: <UnitSystem>{unitSystem},
                      onSelectionChanged: (selection) {
                        if (selection.isNotEmpty) {
                          settingsController.updateUnitSystem(selection.first);
                        }
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Data & privacy',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.cloud_off_outlined,
                        color: colors.primary,
                      ),
                      title: const Text('Offline-first storage'),
                      subtitle: Text(
                        '$savedCount saved ${savedCount == 1 ? 'estimate' : 'estimates'} • No account required',
                      ),
                    ),
                    if (activityLogController != null) ...[
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(
                          Icons.history_toggle_off_outlined,
                          color: colors.primary,
                        ),
                        title: const Text('Activity log'),
                        subtitle: Text(
                          '${activityLogController!.entries.length} timestamped ${activityLogController!.entries.length == 1 ? 'entry' : 'entries'}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ActivityLogScreen(
                                activityLogController: activityLogController!,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                    const Divider(height: 1),
                    if (savedCount == 0)
                      ListTile(
                        leading: Icon(
                          Icons.dataset_outlined,
                          color: colors.primary,
                        ),
                        title: const Text('Load sample estimates'),
                        subtitle: const Text(
                          'Add 4 sample roofs to explore filters and KPIs',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            calculationsController.loadSampleEstimates(),
                      )
                    else
                      ListTile(
                        leading: Icon(
                          Icons.delete_outline,
                          color: colors.error,
                        ),
                        title: Text(
                          'Clear all estimates',
                          style: TextStyle(color: colors.error),
                        ),
                        subtitle: const Text(
                          'Remove all locally saved calculations',
                        ),
                        onTap: () => _confirmClearAll(context),
                      ),
                  ],
                ),
              ),
              if (onReplayOnboarding != null) ...[
                const SizedBox(height: 20),
                Text(
                  'Help',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.slideshow_outlined,
                      color: colors.primary,
                    ),
                    title: const Text('Welcome guide'),
                    subtitle: const Text('Replay the optional intro tour'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: onReplayOnboarding,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Text(
                'About',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.water_drop_outlined,
                    color: colors.primary,
                  ),
                  title: const Text('RainWater Calculator'),
                  subtitle: const Text(
                    'Version 1.0.0+1 • com.example.rainwater_calculator',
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
