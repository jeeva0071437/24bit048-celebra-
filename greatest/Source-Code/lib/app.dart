import 'package:material_ui/material_ui.dart';

import 'providers/calculations_controller.dart';
import 'providers/checklist_controller.dart';
import 'providers/scheduled_events_controller.dart';
import 'providers/settings_controller.dart';
import 'routes/app_tabs.dart';
import 'screens/calculator_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/theme_mode_sheet.dart';

class RainWaterApp extends StatefulWidget {
  const RainWaterApp({
    super.key,
    this.settingsController,
    this.calculationsController,
    this.checklistController,
    this.eventsController,
    this.enableSplash = true,
    this.enableOnboarding = true,
    this.splashDuration = const Duration(milliseconds: 1200),
  });

  final SettingsController? settingsController;
  final CalculationsController? calculationsController;
  final ChecklistController? checklistController;
  final ScheduledEventsController? eventsController;
  final bool enableSplash;
  final bool enableOnboarding;
  final Duration splashDuration;

  @override
  State<RainWaterApp> createState() => _RainWaterAppState();
}

class _RainWaterAppState extends State<RainWaterApp> {
  late final SettingsController _settingsController;
  late final bool _ownsSettingsController;
  late final CalculationsController _calculationsController;
  late final bool _ownsCalculationsController;
  late final ChecklistController _checklistController;
  late final bool _ownsChecklistController;
  late final ScheduledEventsController _eventsController;
  late final bool _ownsEventsController;
  late bool _showSplash;
  late bool _showOnboarding;
  int _selectedIndex = AppTabs.home;

  @override
  void initState() {
    super.initState();
    _ownsSettingsController = widget.settingsController == null;
    _settingsController = widget.settingsController ?? SettingsController();
    _ownsCalculationsController = widget.calculationsController == null;
    _calculationsController =
        widget.calculationsController ?? CalculationsController();
    _ownsChecklistController = widget.checklistController == null;
    _checklistController = widget.checklistController ?? ChecklistController();
    _ownsEventsController = widget.eventsController == null;
    _eventsController = widget.eventsController ?? ScheduledEventsController();
    _showSplash = widget.enableSplash;
    _showOnboarding =
        widget.enableOnboarding && !_settingsController.hasCompletedOnboarding;
  }

  @override
  void dispose() {
    if (_ownsSettingsController) {
      _settingsController.dispose();
    }
    if (_ownsCalculationsController) {
      _calculationsController.dispose();
    }
    if (_ownsChecklistController) {
      _checklistController.dispose();
    }
    if (_ownsEventsController) {
      _eventsController.dispose();
    }
    super.dispose();
  }

  void _finishSplash() {
    if (!mounted) {
      return;
    }
    setState(() {
      _showSplash = false;
      _showOnboarding = widget.enableOnboarding &&
          !_settingsController.hasCompletedOnboarding;
    });
  }

  Future<void> _finishOnboarding() async {
    await _settingsController.completeOnboarding();
    if (!mounted) {
      return;
    }
    setState(() => _showOnboarding = false);
  }

  void _replayOnboarding() {
    setState(() => _showOnboarding = true);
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
              onReplayOnboarding: _replayOnboarding,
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
        final unitSystem = _settingsController.unitSystem;

        return MaterialApp(
          title: 'RainWater Calculator',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: _showSplash
                ? SplashScreen(
                    key: const ValueKey<String>('splash'),
                    duration: widget.splashDuration,
                    onFinished: _finishSplash,
                  )
                : _showOnboarding
                    ? OnboardingScreen(
                        key: const ValueKey<String>('onboarding'),
                        onComplete: _finishOnboarding,
                      )
                    : Builder(
                        key: const ValueKey<String>('app_shell'),
                        builder: (scaffoldContext) {
                          void openSettings() =>
                              _openThemeSettings(scaffoldContext);

                          final destinations = <Widget>[
                            DashboardScreen(
                              calculationsController: _calculationsController,
                              eventsController: _eventsController,
                              unitSystem: unitSystem,
                              themeMode: themeMode,
                              onOpenThemeSettings: openSettings,
                              onCalculate: () => setState(
                                () => _selectedIndex = AppTabs.calculate,
                              ),
                            ),
                            CalculatorScreen(
                              calculationsController: _calculationsController,
                              unitSystem: unitSystem,
                              onUnitSystemChanged:
                                  _settingsController.updateUnitSystem,
                              themeMode: themeMode,
                              onOpenThemeSettings: openSettings,
                            ),
                            HistoryScreen(
                              calculationsController: _calculationsController,
                              unitSystem: unitSystem,
                              themeMode: themeMode,
                              onOpenThemeSettings: openSettings,
                            ),
                            GuideScreen(
                              checklistController: _checklistController,
                              themeMode: themeMode,
                              onOpenThemeSettings: openSettings,
                            ),
                            SettingsScreen(
                              settingsController: _settingsController,
                              calculationsController: _calculationsController,
                              onReplayOnboarding: _replayOnboarding,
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
                              destinations: AppTabs.destinations,
                            ),
                          );
                        },
                      ),
          ),
        );
      },
    );
  }
}
