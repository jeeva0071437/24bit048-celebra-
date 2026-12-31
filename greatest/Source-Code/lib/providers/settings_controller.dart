import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/harvest_calculation.dart';

/// Starter state controller for theme mode and unit system preferences.
class SettingsController extends ChangeNotifier {
  AppSettings _settings = const AppSettings();

  AppSettings get settings => _settings;

  void updateThemeMode(ThemeMode themeMode) {
    _settings = _settings.copyWith(themeMode: themeMode);
    notifyListeners();
  }

  void updateUnitSystem(UnitSystem unitSystem) {
    _settings = _settings.copyWith(unitSystem: unitSystem);
    notifyListeners();
  }
}
