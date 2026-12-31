import 'package:material_ui/material_ui.dart';

import '../widgets/hero_banner_card.dart';
import '../widgets/theme_mode_sheet.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onCalculate,
    this.themeMode = ThemeMode.system,
    this.onOpenThemeSettings,
  });

  final VoidCallback onCalculate;
  final ThemeMode themeMode;
  final VoidCallback? onOpenThemeSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = colors.brightness == Brightness.dark;
    final heroTextColor = isDark ? colors.onPrimaryContainer : colors.onPrimary;
    final heroSubtleColor = heroTextColor.withValues(alpha: 0.78);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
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
          const SizedBox(height: 24),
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
                const SizedBox(height: 18),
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
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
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
      ),
    );
  }
}
