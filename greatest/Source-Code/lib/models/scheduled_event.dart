import 'package:material_ui/material_ui.dart';

/// Category for a dated rainwater task or seasonal event.
enum EventCategory {
  inspection('Inspection', Icons.search_outlined),
  cleaning('Cleaning', Icons.cleaning_services_outlined),
  filter('Filter', Icons.filter_alt_outlined),
  seasonal('Seasonal', Icons.calendar_today_outlined);

  const EventCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Immutable dated task or seasonal event stored locally on-device.
class ScheduledEvent {
  const ScheduledEvent({
    required this.id,
    required this.title,
    required this.category,
    required this.dueDate,
    this.notes = '',
    this.isDone = false,
  });

  final String id;
  final String title;
  final EventCategory category;
  final DateTime dueDate;
  final String notes;
  final bool isDone;

  int daysUntil(DateTime now) {
    final start = DateTime(now.year, now.month, now.day);
    final target = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return target.difference(start).inDays;
  }

  bool isOverdue(DateTime now) => !isDone && daysUntil(now) < 0;

  String countdownLabel(DateTime now) {
    if (isDone) {
      return 'Done';
    }
    final days = daysUntil(now);
    if (days < 0) {
      return 'Overdue ${-days}d';
    }
    if (days == 0) {
      return 'Today';
    }
    if (days == 1) {
      return '1 day';
    }
    return '$days days';
  }

  ScheduledEvent copyWith({
    String? id,
    String? title,
    EventCategory? category,
    DateTime? dueDate,
    String? notes,
    bool? isDone,
  }) {
    return ScheduledEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      dueDate: dueDate ?? this.dueDate,
      notes: notes ?? this.notes,
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'category': category.name,
      'dueDate': DateTime(dueDate.year, dueDate.month, dueDate.day)
          .toIso8601String(),
      'notes': notes,
      'isDone': isDone,
    };
  }

  factory ScheduledEvent.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category'];
    return ScheduledEvent(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Scheduled task',
      category: EventCategory.values.firstWhere(
        (cat) => cat.name == rawCategory,
        orElse: () => EventCategory.inspection,
      ),
      dueDate: DateTime.tryParse((json['dueDate'] as String?) ?? '') ??
          DateTime.now(),
      notes: (json['notes'] as String?) ?? '',
      isDone: json['isDone'] == true,
    );
  }
}
