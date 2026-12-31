import 'package:material_ui/material_ui.dart';

import 'providers/settings_controller.dart';
import 'routes/app_tabs.dart';
import 'screens/calculator_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/theme_mode_sheet.dart';

class RainWaterApp extends StatefulWidget {
  const RainWaterApp({super.key, this.settingsController});

  final SettingsController? settingsController;

  @override
  State<RainWaterApp> createState() => _RainWaterAppState();
}

class _RainWaterAppState extends State<RainWaterApp> {
  late final SettingsController _settingsController;
  late final bool _ownsController;
  int _selectedIndex = AppTabs.home;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.settingsController == null;
    _settingsController = widget.settingsController ?? SettingsController();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _settingsController.dispose();
    }
    super.dispose();
  }

  void _openThemeSettings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return ListenableBuilder(
          listenable: _settingsController,
          builder: (context, _) {
            return ThemeModeSheet(
              selectedThemeMode: _settingsController.themeMode,
              selectedUnitSystem: _settingsController.unitSystem,
              onThemeModeChanged: _settingsController.updateThemeMode,
              onUnitSystemChanged: _settingsController.updateUnitSystem,
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settingsController,
      builder: (context, _) {
        final themeMode = _settingsController.themeMode;

        return MaterialApp(
          title: 'RainWater Calculator',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          home: Builder(
            builder: (scaffoldContext) {
              void openSettings() => _openThemeSettings(scaffoldContext);

              final destinations = <Widget>[
                DashboardScreen(
                  themeMode: themeMode,
                  onOpenThemeSettings: openSettings,
                  onCalculate: () =>
                      setState(() => _selectedIndex = AppTabs.calculate),
                ),
                CalculatorScreen(
                  themeMode: themeMode,
                  onOpenThemeSettings: openSettings,
                ),
                HistoryScreen(
                  themeMode: themeMode,
                  onOpenThemeSettings: openSettings,
                ),
                GuideScreen(
                  themeMode: themeMode,
                  onOpenThemeSettings: openSettings,
                ),
              ];

              return Scaffold(
                body: IndexedStack(
                  index: _selectedIndex,
                  children: destinations,
                ),
                bottomNavigationBar: NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) =>
                      setState(() => _selectedIndex = index),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.calculate_outlined),
                      selectedIcon: Icon(Icons.calculate),
                      label: 'Calculate',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.history_outlined),
                      selectedIcon: Icon(Icons.history),
                      label: 'History',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.menu_book_outlined),
                      selectedIcon: Icon(Icons.menu_book),
                      label: 'Guide',
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
