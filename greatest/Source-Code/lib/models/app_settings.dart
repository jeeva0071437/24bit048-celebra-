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

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'themeMode': themeMode.name,
      'unitSystem': unitSystem.name,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final rawTheme = json['themeMode'];
    final rawUnit = json['unitSystem'];

    final themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == rawTheme,
      orElse: () => ThemeMode.system,
    );
    final unitSystem = UnitSystem.values.firstWhere(
      (unit) => unit.name == rawUnit,
      orElse: () => UnitSystem.metric,
    );

    return AppSettings(
      themeMode: themeMode,
      unitSystem: unitSystem,
    );
  }
}
