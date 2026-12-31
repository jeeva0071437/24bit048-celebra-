import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/harvest_calculation.dart';
import '../providers/activity_log_controller.dart';
import '../providers/calculations_controller.dart';
import '../providers/checklist_controller.dart';
import '../providers/profile_controller.dart';
import '../providers/scheduled_events_controller.dart';
import '../providers/settings_controller.dart';
import 'activity_log_screen.dart';
import 'backup_export_screen.dart';
import 'profile_screen.dart';

/// Persistent 5th tab screen for theme, reminders, language, storage, privacy, and About.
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

  static const List<int> _leadDayOptions = <int>[1, 3, 7, 14];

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

  void _showPrivacyDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Privacy & offline storage'),
          content: const Text(
            'RainWater Calculator stores all estimates, schedules, checklists, '
            'and profile details strictly on your device using SharedPreferences. '
            'No account, cloud sync, analytics, or external network requests are used.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Got it'),
            ),
          ],
        );
      },
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'RainWater Calculator',
      applicationVersion: '1.0.0+1',
      applicationIcon: const Icon(Icons.water_drop_outlined, size: 36),
      children: const <Widget>[
        Text(
          'Offline-first rooftop rainwater harvesting planner, tank sizing '
          'estimator, and seasonal maintenance tracker.',
        ),
      ],
    );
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
            ?eventsController,
            ?checklistController,
            ?activityLogController,
          ],
        ),
        builder: (context, _) {
          final themeMode = settingsController.themeMode;
          final unitSystem = settingsController.unitSystem;
          final remindersEnabled = settingsController.remindersEnabled;
          final leadDays = settingsController.reminderLeadDays;
          final language = settingsController.language;
          final loggingEnabled = settingsController.activityLoggingEnabled;

          final savedCount = calculationsController.calculations.length;
          final eventsCount = eventsController?.events.length ?? 0;
          final checklistDone = checklistController?.completedIds.length ?? 0;
          final logCount = activityLogController?.entries.length ?? 0;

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
              const _SettingsSectionTitle('Theme'),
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
              const _SettingsSectionTitle('Measurement units'),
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
              const _SettingsSectionTitle('Reminders'),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      secondary: Icon(
                        Icons.notifications_active_outlined,
                        color: colors.primary,
                      ),
                      title: const Text('Due-date reminders'),
                      subtitle: Text(
                        remindersEnabled
                            ? 'Highlight tasks due within $leadDays ${leadDays == 1 ? 'day' : 'days'}'
                            : 'Due-date alert banners paused',
                      ),
                      value: remindersEnabled,
                      onChanged: settingsController.updateRemindersEnabled,
                    ),
                    if (remindersEnabled) ...[
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Alert lead time',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _leadDayOptions
                                  .map(
                                    (days) => ChoiceChip(
                                      label: Text(
                                        days == 1 ? '1 day' : '$days days',
                                      ),
                                      selected: leadDays == days,
                                      onSelected: (_) => settingsController
                                          .updateReminderLeadDays(days),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const _SettingsSectionTitle('Language'),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: DropdownButtonFormField<AppLanguage>(
                    initialValue: language,
                    decoration: const InputDecoration(
                      labelText: 'App language',
                      prefixIcon: Icon(Icons.translate_outlined),
                    ),
                    items: AppLanguage.values
                        .map(
                          (item) => DropdownMenuItem<AppLanguage>(
                            value: item,
                            child: Text(item.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        settingsController.updateLanguage(value);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const _SettingsSectionTitle('Storage'),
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
                        '$savedCount estimates • $eventsCount events • $checklistDone checklist done',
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
                          '$logCount timestamped ${logCount == 1 ? 'entry' : 'entries'}',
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
                    ListTile(
                      leading: Icon(
                        Icons.import_export_outlined,
                        color: colors.primary,
                      ),
                      title: const Text('Backup & export'),
                      subtitle: const Text('JSON backup/restore • CSV • PDF'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => BackupExportScreen(
                              calculationsController: calculationsController,
                              settingsController: settingsController,
                              eventsController: eventsController,
                              checklistController: checklistController,
                              profileController: profileController,
                              activityLogController: activityLogController,
                            ),
                          ),
                        );
                      },
                    ),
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
              const SizedBox(height: 20),
              const _SettingsSectionTitle('Privacy'),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: Icon(
                        Icons.receipt_long_outlined,
                        color: colors.primary,
                      ),
                      title: const Text('Record activity log'),
                      subtitle: const Text(
                        'Save local timestamps when preferences or estimates change',
                      ),
                      value: loggingEnabled,
                      onChanged: settingsController.updateActivityLoggingEnabled,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.lock_outline,
                        color: colors.primary,
                      ),
                      title: const Text('Privacy notice'),
                      subtitle: const Text('No account, cloud sync, or tracking'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showPrivacyDialog(context),
                    ),
                  ],
                ),
              ),
              if (onReplayOnboarding != null) ...[
                const SizedBox(height: 20),
                const _SettingsSectionTitle('Help'),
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
              const _SettingsSectionTitle('About'),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.water_drop_outlined,
                        color: colors.primary,
                      ),
                      title: const Text('RainWater Calculator'),
                      subtitle: const Text(
                        'Version 1.0.0+1 • com.example.rainwater_calculator',
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.info_outline,
                        color: colors.primary,
                      ),
                      title: const Text('App details & licenses'),
                      subtitle: const Text('Material 3 • Offline Flutter app'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showAboutDialog(context),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SettingsSectionTitle extends StatelessWidget {
  const _SettingsSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
    );
  }
}
