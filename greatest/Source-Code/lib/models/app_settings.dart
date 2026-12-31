import 'package:material_ui/material_ui.dart';

/// Supported display language preference stored locally.
enum AppLanguage {
  english('English', 'en'),
  tamil('தமிழ் (Tamil)', 'ta'),
  hindi('हिन्दी (Hindi)', 'hi'),
  spanish('Español (Spanish)', 'es');

  const AppLanguage(this.label, this.code);

  final String label;
  final String code;
}

/// User preferences persisted locally on-device.
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.hasCompletedOnboarding = false,
    this.remindersEnabled = true,
    this.reminderLeadDays = 3,
    this.language = AppLanguage.english,
    this.activityLoggingEnabled = true,
  });

  final ThemeMode themeMode;
  final bool hasCompletedOnboarding;
  final bool remindersEnabled;
  final int reminderLeadDays;
  final AppLanguage language;
  final bool activityLoggingEnabled;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? hasCompletedOnboarding,
    bool? remindersEnabled,
    int? reminderLeadDays,
    AppLanguage? language,
    bool? activityLoggingEnabled,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      reminderLeadDays: reminderLeadDays ?? this.reminderLeadDays,
      language: language ?? this.language,
      activityLoggingEnabled:
          activityLoggingEnabled ?? this.activityLoggingEnabled,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'themeMode': themeMode.name,
      'hasCompletedOnboarding': hasCompletedOnboarding,
      'remindersEnabled': remindersEnabled,
      'reminderLeadDays': reminderLeadDays,
      'language': language.name,
      'activityLoggingEnabled': activityLoggingEnabled,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final rawTheme = json['themeMode'];
    final rawOnboarding = json['hasCompletedOnboarding'];
    final rawReminders = json['remindersEnabled'];
    final rawLeadDays = (json['reminderLeadDays'] as num?)?.toInt();
    final rawLanguage = json['language'];
    final rawLogging = json['activityLoggingEnabled'];

    final themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == rawTheme,
      orElse: () => ThemeMode.system,
    );
    final language = AppLanguage.values.firstWhere(
      (lang) => lang.name == rawLanguage,
      orElse: () => AppLanguage.english,
    );

    const allowedLeadDays = <int>{1, 3, 7, 14};
    final leadDays =
        (rawLeadDays != null && allowedLeadDays.contains(rawLeadDays))
            ? rawLeadDays
            : 3;

    return AppSettings(
      themeMode: themeMode,
      hasCompletedOnboarding: rawOnboarding == true,
      remindersEnabled: rawReminders is bool ? rawReminders : true,
      reminderLeadDays: leadDays,
      language: language,
      activityLoggingEnabled: rawLogging is bool ? rawLogging : true,
    );
  }
}
