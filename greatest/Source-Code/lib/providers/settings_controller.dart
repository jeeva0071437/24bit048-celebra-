import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../core/app_constants.dart';
import '../models/activity_log_entry.dart';
import '../models/app_settings.dart';
import '../models/harvest_calculation.dart';
import '../services/local_storage_service.dart';
import 'activity_log_controller.dart';

/// State controller for theme mode, unit system, and onboarding preferences.
class SettingsController extends ChangeNotifier {
  SettingsController({this._storage, this._activityLog});

  final LocalStorageService? _storage;
  final ActivityLogController? _activityLog;
  AppSettings _settings = const AppSettings();

  AppSettings get settings => _settings;

  ThemeMode get themeMode => _settings.themeMode;

  UnitSystem get unitSystem => _settings.unitSystem;

  bool get hasCompletedOnboarding => _settings.hasCompletedOnboarding;

  /// Loads persisted settings, falling back to defaults if missing or invalid.
  Future<void> load() async {
    final raw = _storage?.readString(AppConstants.settingsStorageKey);
    if (raw == null || raw.isEmpty) {
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _settings = AppSettings.fromJson(decoded);
        notifyListeners();
      }
    } on FormatException {
      _settings = const AppSettings();
    }
  }

  Future<void> updateThemeMode(ThemeMode themeMode) async {
    if (_settings.themeMode == themeMode) {
      return;
    }
    _settings = _settings.copyWith(themeMode: themeMode);
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.settings,
      title: 'Changed theme mode',
      details: 'Switched to ${themeMode.name}',
    );
  }

  Future<void> updateUnitSystem(UnitSystem unitSystem) async {
    if (_settings.unitSystem == unitSystem) {
      return;
    }
    _settings = _settings.copyWith(unitSystem: unitSystem);
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.settings,
      title: 'Changed unit system',
      details: unitSystem.label,
    );
  }

  Future<void> completeOnboarding() async {
    if (_settings.hasCompletedOnboarding) {
      return;
    }
    _settings = _settings.copyWith(hasCompletedOnboarding: true);
    notifyListeners();
    await _persist();
  }

  Future<void> resetOnboarding() async {
    if (!_settings.hasCompletedOnboarding) {
      return;
    }
    _settings = _settings.copyWith(hasCompletedOnboarding: false);
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final storage = _storage;
    if (storage == null) {
      return;
    }
    await storage.writeString(
      AppConstants.settingsStorageKey,
      jsonEncode(_settings.toJson()),
    );
  }
}
