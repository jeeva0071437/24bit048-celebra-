import 'package:material_ui/material_ui.dart';

/// Upcoming seasonal or maintenance countdown item for the dashboard.
class SeasonalCountdown {
  const SeasonalCountdown({
    required this.id,
    required this.title,
    required this.note,
    required this.dueDate,
    required this.daysRemaining,
    required this.icon,
  });

  final String id;
  final String title;
  final String note;
  final DateTime dueDate;
  final int daysRemaining;
  final IconData icon;

  bool get isUrgent => daysRemaining <= 14;

  String get countdownLabel {
    if (daysRemaining <= 0) {
      return 'Today';
    }
    if (daysRemaining == 1) {
      return '1 day';
    }
    return '$daysRemaining days';
  }
}

/// Computes deterministic upcoming rainwater maintenance countdowns.
abstract final class SeasonalScheduleService {
  static List<SeasonalCountdown> upcomingMilestones({DateTime? now}) {
    final reference = _dateOnly(now ?? DateTime.now());

    final items = <SeasonalCountdown>[
      _buildItem(
        id: 'first_flush',
        title: 'First-flush check',
        note: 'Inspect diverter chamber & screen',
        dueDate: _nextFirstOfMonth(reference),
        reference: reference,
        icon: Icons.filter_alt_outlined,
      ),
      _buildItem(
        id: 'gutter_flush',
        title: 'Quarterly gutter flush',
        note: 'Clear leaves and check downspouts',
        dueDate: _nextQuarterlyDate(reference),
        reference: reference,
        icon: Icons.cleaning_services_outlined,
      ),
      _buildItem(
        id: 'monsoon_prep',
        title: 'Monsoon prep window',
        note: 'Check tank lid seals & overflow mesh',
        dueDate: _nextAnnualDate(reference, month: 6, day: 1),
        reference: reference,
        icon: Icons.umbrella_outlined,
      ),
      _buildItem(
        id: 'tank_clean',
        title: 'Post-season tank clean',
        note: 'Drain sediment and disinfect walls',
        dueDate: _nextAnnualDate(reference, month: 11, day: 1),
        reference: reference,
        icon: Icons.water_damage_outlined,
      ),
    ];

    items.sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));
    return items;
  }

  static SeasonalCountdown _buildItem({
    required String id,
    required String title,
    required String note,
    required DateTime dueDate,
    required DateTime reference,
    required IconData icon,
  }) {
    return SeasonalCountdown(
      id: id,
      title: title,
      note: note,
      dueDate: dueDate,
      daysRemaining: dueDate.difference(reference).inDays,
      icon: icon,
    );
  }

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static DateTime _nextFirstOfMonth(DateTime reference) {
    if (reference.day == 1) {
      return reference;
    }
    if (reference.month == 12) {
      return DateTime(reference.year + 1, 1, 1);
    }
    return DateTime(reference.year, reference.month + 1, 1);
  }

  static DateTime _nextQuarterlyDate(DateTime reference) {
    const months = <int>[3, 6, 9, 12];
    for (final month in months) {
      final candidate = DateTime(reference.year, month, 1);
      if (!candidate.isBefore(reference)) {
        return candidate;
      }
    }
    return DateTime(reference.year + 1, 3, 1);
  }

  static DateTime _nextAnnualDate(
    DateTime reference, {
    required int month,
    required int day,
  }) {
    final thisYear = DateTime(reference.year, month, day);
    if (!thisYear.isBefore(reference)) {
      return thisYear;
    }
    return DateTime(reference.year + 1, month, day);
  }
}
