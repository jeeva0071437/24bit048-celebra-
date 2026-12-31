import 'package:material_ui/material_ui.dart';

/// Domain category for an offline activity log entry.
enum ActivityCategory {
  calculation('Estimate', Icons.calculate_outlined),
  event('Schedule', Icons.event_note_outlined),
  checklist('Checklist', Icons.checklist_outlined),
  settings('Settings', Icons.tune_outlined);

  const ActivityCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Immutable offline activity log entry with a local timestamp.
class ActivityLogEntry {
  const ActivityLogEntry({
    required this.id,
    required this.category,
    required this.title,
    this.details = '',
    required this.timestamp,
  });

  final String id;
  final ActivityCategory category;
  final String title;
  final String details;
  final DateTime timestamp;

  /// Returns a compact `YYYY-MM-DD HH:MM` timestamp string.
  String formattedTimestamp() {
    final y = timestamp.year.toString().padLeft(4, '0');
    final m = timestamp.month.toString().padLeft(2, '0');
    final d = timestamp.day.toString().padLeft(2, '0');
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'category': category.name,
      'title': title,
      'details': details,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ActivityLogEntry.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category'];
    return ActivityLogEntry(
      id: (json['id'] as String?) ?? '',
      category: ActivityCategory.values.firstWhere(
        (item) => item.name == rawCategory,
        orElse: () => ActivityCategory.calculation,
      ),
      title: (json['title'] as String?) ?? 'Activity recorded',
      details: (json['details'] as String?) ?? '',
      timestamp: DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
