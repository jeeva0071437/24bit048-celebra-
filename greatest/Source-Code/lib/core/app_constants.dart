/// Shared configuration constants for RainWater Calculator.
abstract final class AppConstants {
  static const String calculationsStorageKey = 'rainwater_calculations_v1';
  static const String settingsStorageKey = 'rainwater_settings_v1';
  static const String checklistStorageKey = 'rainwater_checklist_v1';
  static const String eventsStorageKey = 'rainwater_events_v1';
  static const String activityLogStorageKey = 'rainwater_activity_log_v1';
  static const String profileStorageKey = 'rainwater_profile_v1';
  static const int maxActivityLogEntries = 200;

  static const double defaultFirstFlushMmPerEvent = 2.0;
  static const double defaultDailyLitersPerPerson = 135.0;
  static const double maxReasonableRoofAreaSqMeters = 100000.0;
  static const double maxReasonableRainfallMm = 20000.0;

  static const List<int> standardTankTiersLiters = <int>[
    500,
    1000,
    2000,
    3000,
    5000,
    7500,
    10000,
    15000,
    20000,
  ];
}
