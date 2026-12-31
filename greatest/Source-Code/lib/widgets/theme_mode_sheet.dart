import 'package:material_ui/material_ui.dart';

import '../models/harvest_calculation.dart';

/// Bottom sheet for selecting light, dark, or system theme and unit system.
class ThemeModeSheet extends StatelessWidget {
  const ThemeModeSheet({
    super.key,
    required this.selectedThemeMode,
    required this.selectedUnitSystem,
    required this.onThemeModeChanged,
    required this.onUnitSystemChanged,
    this.onReplayOnboarding,
  });

  final ThemeMode selectedThemeMode;
  final UnitSystem selectedUnitSystem;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<UnitSystem> onUnitSystemChanged;
  final VoidCallback? onReplayOnboarding;

  static IconData iconForThemeMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => Icons.brightness_auto_outlined,
      ThemeMode.light => Icons.light_mode_outlined,
      ThemeMode.dark => Icons.dark_mode_outlined,
    };
  }

  static String labelForThemeMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => 'System',
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Appearance', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Choose how RainWater Calculator looks on your device.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            _ThemeOptionTile(
              icon: Icons.brightness_auto_outlined,
              title: 'System default',
              subtitle: 'Match your device theme automatically',
              selected: selectedThemeMode == ThemeMode.system,
              onTap: () => onThemeModeChanged(ThemeMode.system),
            ),
            const SizedBox(height: 8),
            _ThemeOptionTile(
              icon: Icons.light_mode_outlined,
              title: 'Light',
              subtitle: 'Bright surfaces tuned for daylight use',
              selected: selectedThemeMode == ThemeMode.light,
              onTap: () => onThemeModeChanged(ThemeMode.light),
            ),
            const SizedBox(height: 8),
            _ThemeOptionTile(
              icon: Icons.dark_mode_outlined,
              title: 'Dark',
              subtitle: 'Low-glare palette for comfortable night reading',
              selected: selectedThemeMode == ThemeMode.dark,
              onTap: () => onThemeModeChanged(ThemeMode.dark),
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 10),
            Text('Preferred units', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            SizedBox(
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
                selected: <UnitSystem>{selectedUnitSystem},
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    onUnitSystemChanged(selection.first);
                  }
                },
              ),
            ),
            if (onReplayOnboarding != null) ...[
              const SizedBox(height: 10),
              const Divider(),
              const SizedBox(height: 4),
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: Icon(Icons.slideshow_outlined, color: colors.primary),
                title: const Text('Welcome guide'),
                subtitle: const Text('Replay the optional intro tour'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).pop();
                  onReplayOnboarding!();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ThemeOptionTile extends StatelessWidget {
  const _ThemeOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? colors.secondaryContainer
          : colors.surfaceContainerHighest.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(16),
      child: ListTile(
        leading: Icon(
          icon,
          color: selected ? colors.onSecondaryContainer : colors.onSurfaceVariant,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: selected ? colors.onSecondaryContainer : colors.onSurface,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            color: selected
                ? colors.onSecondaryContainer.withValues(alpha: 0.85)
                : colors.onSurfaceVariant,
          ),
        ),
        trailing: selected
            ? Icon(Icons.check_circle, color: colors.primary)
            : Icon(Icons.circle_outlined, color: colors.outline),
        onTap: onTap,
      ),
    );
  }
}
