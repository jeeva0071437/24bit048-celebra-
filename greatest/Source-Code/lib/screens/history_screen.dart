import 'package:material_ui/material_ui.dart';

import '../widgets/theme_mode_sheet.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({
    super.key,
    this.themeMode = ThemeMode.system,
    this.onOpenThemeSettings,
  });

  final ThemeMode themeMode;
  final VoidCallback? onOpenThemeSettings;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          if (onOpenThemeSettings != null)
            IconButton(
              tooltip: 'Theme: ${ThemeModeSheet.labelForThemeMode(themeMode)}',
              onPressed: onOpenThemeSettings,
              icon: Icon(ThemeModeSheet.iconForThemeMode(themeMode)),
            ),
        ],
      ),
      body: const Center(child: Text('No saved calculations')),
    );
  }
}
