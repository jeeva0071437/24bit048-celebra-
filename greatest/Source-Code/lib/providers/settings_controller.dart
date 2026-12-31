import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../core/app_constants.dart';
import '../models/activity_log_entry.dart';
import '../models/app_settings.dart';
import '../models/harvest_calculation.dart';
import '../services/local_storage_service.dart';
import 'activity_log_controller.dart';

/// State controller for theme, unit, reminder, language, and privacy settings.
class SettingsController extends ChangeNotifier {
  SettingsController({this._storage, this._activityLog});

  final LocalStorageService? _storage;
  final ActivityLogController? _activityLog;
  AppSettings _settings = const AppSettings();

  AppSettings get settings => _settings;

  ThemeMode get themeMode => _settings.themeMode;

  UnitSystem get unitSystem => _settings.unitSystem;

  bool get hasCompletedOnboarding => _settings.hasCompletedOnboarding;

  bool get remindersEnabled => _settings.remindersEnabled;

  int get reminderLeadDays => _settings.reminderLeadDays;

  AppLanguage get language => _settings.language;

  bool get activityLoggingEnabled => _settings.activityLoggingEnabled;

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
    await _recordSettingChange(
      'Changed theme mode',
      'Switched to ${themeMode.name}',
    );
  }

  Future<void> updateUnitSystem(UnitSystem unitSystem) async {
    if (_settings.unitSystem == unitSystem) {
      return;
    }
    _settings = _settings.copyWith(unitSystem: unitSystem);
    notifyListeners();
    await _persist();
    await _recordSettingChange('Changed unit system', unitSystem.label);
  }

  Future<void> updateRemindersEnabled(bool enabled) async {
    if (_settings.remindersEnabled == enabled) {
      return;
    }
    _settings = _settings.copyWith(remindersEnabled: enabled);
    notifyListeners();
    await _persist();
    await _recordSettingChange(
      enabled ? 'Enabled due-date reminders' : 'Paused due-date reminders',
      'Lead time: ${_settings.reminderLeadDays}d',
    );
  }

  Future<void> updateReminderLeadDays(int days) async {
    if (_settings.reminderLeadDays == days) {
      return;
    }
    _settings = _settings.copyWith(reminderLeadDays: days);
    notifyListeners();
    await _persist();
    await _recordSettingChange(
      'Updated reminder lead time',
      '$days ${days == 1 ? 'day' : 'days'} before due date',
    );
  }

  Future<void> updateLanguage(AppLanguage language) async {
    if (_settings.language == language) {
      return;
    }
    _settings = _settings.copyWith(language: language);
    notifyListeners();
    await _persist();
    await _recordSettingChange('Changed language', language.label);
  }

  Future<void> updateActivityLoggingEnabled(bool enabled) async {
    if (_settings.activityLoggingEnabled == enabled) {
      return;
    }
    _settings = _settings.copyWith(activityLoggingEnabled: enabled);
    notifyListeners();
    await _persist();
    if (enabled) {
      await _activityLog?.record(
        category: ActivityCategory.settings,
        title: 'Enabled activity logging',
      );
    }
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

  Future<void> replaceAll(AppSettings settings) async {
    _settings = settings;
    notifyListeners();
    await _persist();
  }

  Future<void> _recordSettingChange(String title, String details) async {
    if (!_settings.activityLoggingEnabled) {
      return;
    }
    await _activityLog?.record(
      category: ActivityCategory.settings,
      title: title,
      details: details,
    );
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
