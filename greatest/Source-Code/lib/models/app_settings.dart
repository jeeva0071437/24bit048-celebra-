import 'package:material_ui/material_ui.dart';

import 'harvest_calculation.dart';

/// User preferences persisted locally on-device.
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.unitSystem = UnitSystem.metric,
  });

  final ThemeMode themeMode;
  final UnitSystem unitSystem;

  AppSettings copyWith({
    ThemeMode? themeMode,
    UnitSystem? unitSystem,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      unitSystem: unitSystem ?? this.unitSystem,
    );
  }
}
