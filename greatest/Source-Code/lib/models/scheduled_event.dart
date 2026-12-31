import 'package:material_ui/material_ui.dart';

/// Whether a scheduled entry is an actionable task or a target milestone.
enum EventKind {
  task('Task', Icons.task_alt_outlined),
  milestone('Milestone', Icons.flag_outlined);

  const EventKind(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Priority level for a dated task or milestone.
enum EventPriority {
  low('Low', 0),
  medium('Medium', 1),
  high('High', 2);

  const EventPriority(this.label, this.weight);

  final String label;
  final int weight;
}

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

/// Family or household member role assigned to a rainwater event.
enum HelperRole {
  coordinator('Coordinator'),
  roof('Roof & Gutter'),
  plumbing('Plumbing & Filter'),
  tank('Tank & Safety'),
  observer('Observer');

  const HelperRole(this.label);

  final String label;
}

/// Attendance / availability RSVP state for an assigned helper.
enum RsvpStatus {
  pending('Pending'),
  confirmed('Confirmed'),
  declined('Declined');

  const RsvpStatus(this.label);

  final String label;
}

/// Household helper assigned to a dated task or milestone.
class EventHelper {
  const EventHelper({
    required this.id,
    required this.name,
    required this.role,
    this.rsvp = RsvpStatus.pending,
  });

  final String id;
  final String name;
  final HelperRole role;
  final RsvpStatus rsvp;

  EventHelper copyWith({
    String? id,
    String? name,
    HelperRole? role,
    RsvpStatus? rsvp,
  }) {
    return EventHelper(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      rsvp: rsvp ?? this.rsvp,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'role': role.name,
      'rsvp': rsvp.name,
    };
  }

  factory EventHelper.fromJson(Map<String, dynamic> json) {
    final rawRole = json['role'];
    final rawRsvp = json['rsvp'];

    return EventHelper(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Helper',
      role: HelperRole.values.firstWhere(
        (item) => item.name == rawRole,
        orElse: () => HelperRole.observer,
      ),
      rsvp: RsvpStatus.values.firstWhere(
        (item) => item.name == rawRsvp,
        orElse: () => RsvpStatus.pending,
      ),
    );
  }
}

/// Immutable dated task or milestone stored locally on-device.
class ScheduledEvent {
  const ScheduledEvent({
    required this.id,
    required this.title,
    required this.category,
    required this.dueDate,
    this.kind = EventKind.task,
    this.priority = EventPriority.medium,
    this.linkedCalculationId,
    this.helpers = const <EventHelper>[],
    this.notes = '',
    this.isDone = false,
  });

  final String id;
  final String title;
  final EventCategory category;
  final DateTime dueDate;
  final EventKind kind;
  final EventPriority priority;
  final String? linkedCalculationId;
  final List<EventHelper> helpers;
  final String notes;
  final bool isDone;

  int get confirmedHelperCount =>
      helpers.where((h) => h.rsvp == RsvpStatus.confirmed).length;

  int get pendingHelperCount =>
      helpers.where((h) => h.rsvp == RsvpStatus.pending).length;

  int get declinedHelperCount =>
      helpers.where((h) => h.rsvp == RsvpStatus.declined).length;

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
    EventKind? kind,
    EventPriority? priority,
    String? linkedCalculationId,
    bool clearLinkedCalculation = false,
    List<EventHelper>? helpers,
    String? notes,
    bool? isDone,
  }) {
    return ScheduledEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      dueDate: dueDate ?? this.dueDate,
      kind: kind ?? this.kind,
      priority: priority ?? this.priority,
      linkedCalculationId: clearLinkedCalculation
          ? null
          : (linkedCalculationId ?? this.linkedCalculationId),
      helpers: helpers ?? this.helpers,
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
      'kind': kind.name,
      'priority': priority.name,
      'linkedCalculationId': linkedCalculationId,
      'helpers': helpers.map((h) => h.toJson()).toList(),
      'notes': notes,
      'isDone': isDone,
    };
  }

  factory ScheduledEvent.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category'];
    final rawKind = json['kind'];
    final rawPriority = json['priority'];
    final rawLinked = json['linkedCalculationId'];
    final rawHelpers = json['helpers'];

    return ScheduledEvent(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Scheduled task',
      category: EventCategory.values.firstWhere(
        (cat) => cat.name == rawCategory,
        orElse: () => EventCategory.inspection,
      ),
      dueDate: DateTime.tryParse((json['dueDate'] as String?) ?? '') ??
          DateTime.now(),
      kind: EventKind.values.firstWhere(
        (item) => item.name == rawKind,
        orElse: () => EventKind.task,
      ),
      priority: EventPriority.values.firstWhere(
        (item) => item.name == rawPriority,
        orElse: () => EventPriority.medium,
      ),
      linkedCalculationId:
          rawLinked is String && rawLinked.isNotEmpty ? rawLinked : null,
      helpers: rawHelpers is List<dynamic>
          ? rawHelpers
              .whereType<Map<String, dynamic>>()
              .map(EventHelper.fromJson)
              .toList()
          : const <EventHelper>[],
      notes: (json['notes'] as String?) ?? '',
      isDone: json['isDone'] == true,
    );
  }
}
