import 'package:material_ui/material_ui.dart';

/// Workflow status for a dated celebration task or milestone.
enum EventStatus {
  todo('To do', Icons.radio_button_unchecked),
  inProgress('In progress', Icons.timelapse_outlined),
  blocked('Blocked', Icons.block_outlined),
  completed('Completed', Icons.check_circle_outline);

  const EventStatus(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Whether a scheduled entry is an actionable task or a target milestone.
enum EventKind {
  task('Task', Icons.task_alt_outlined),
  milestone('Milestone', Icons.flag_outlined);

  const EventKind(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Priority level for a dated celebration task or milestone.
enum EventPriority {
  low('Low', 0),
  medium('Medium', 1),
  high('High', 2);

  const EventPriority(this.label, this.weight);

  final String label;
  final int weight;
}

/// Category for a dated celebration task or event.
enum EventCategory {
  party('Party & Venue', Icons.celebration_outlined),
  gifts('Gifts & Cards', Icons.card_giftcard_outlined),
  invites('Invites & Guests', Icons.mail_outline),
  decor('Cake & Decor', Icons.cake_outlined);

  const EventCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Family or friend role assigned to a celebration event.
enum HelperRole {
  host('Host'),
  decor('Decor & Setup'),
  catering('Cake & Food'),
  music('Music & Games'),
  guest('Guest');

  const HelperRole(this.label);

  final String label;
}

/// Attendance / availability RSVP state for an assigned helper or guest.
enum RsvpStatus {
  pending('Pending'),
  confirmed('Confirmed'),
  declined('Declined');

  const RsvpStatus(this.label);

  final String label;
}

/// Family member or helper assigned to a celebration task or event.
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
        orElse: () => HelperRole.guest,
      ),
      rsvp: RsvpStatus.values.firstWhere(
        (item) => item.name == rawRsvp,
        orElse: () => RsvpStatus.pending,
      ),
    );
  }
}

/// Immutable dated celebration task or milestone stored locally on-device.
class ScheduledEvent {
  const ScheduledEvent({
    required this.id,
    required this.title,
    required this.category,
    required this.dueDate,
    this.kind = EventKind.task,
    this.priority = EventPriority.medium,
    this.linkedBirthdayId,
    this.helpers = const <EventHelper>[],
    this.notes = '',
    bool isDone = false,
    EventStatus? status,
  }) : status = status ?? (isDone ? EventStatus.completed : EventStatus.todo);

  final String id;
  final String title;
  final EventCategory category;
  final DateTime dueDate;
  final EventKind kind;
  final EventPriority priority;
  final String? linkedBirthdayId;
  final List<EventHelper> helpers;
  final String notes;
  final EventStatus status;

  bool get isDone => status == EventStatus.completed;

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

  bool isDueSoon(DateTime now, {int withinDays = 7}) {
    if (isDone) {
      return false;
    }
    final days = daysUntil(now);
    return days >= 0 && days <= withinDays;
  }

  String? dueAlertLabel(DateTime now, {int withinDays = 7}) {
    if (isDone) {
      return null;
    }
    final days = daysUntil(now);
    if (days < 0) {
      return 'Overdue';
    }
    if (days == 0) {
      return 'Due today';
    }
    if (days <= withinDays) {
      return 'Due soon';
    }
    return null;
  }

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
    String? linkedBirthdayId,
    bool clearLinkedBirthday = false,
    List<EventHelper>? helpers,
    String? notes,
    bool? isDone,
    EventStatus? status,
  }) {
    final resolvedStatus = status ??
        (isDone == null
            ? this.status
            : (isDone ? EventStatus.completed : EventStatus.todo));

    return ScheduledEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      dueDate: dueDate ?? this.dueDate,
      kind: kind ?? this.kind,
      priority: priority ?? this.priority,
      linkedBirthdayId: clearLinkedBirthday
          ? null
          : (linkedBirthdayId ?? this.linkedBirthdayId),
      helpers: helpers ?? this.helpers,
      notes: notes ?? this.notes,
      status: resolvedStatus,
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
      'linkedBirthdayId': linkedBirthdayId,
      'helpers': helpers.map((h) => h.toJson()).toList(),
      'notes': notes,
      'status': status.name,
      'isDone': isDone,
    };
  }

  factory ScheduledEvent.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category'];
    final rawKind = json['kind'];
    final rawPriority = json['priority'];
    final rawLinked = json['linkedBirthdayId'];
    final rawHelpers = json['helpers'];
    final rawStatus = json['status'];
    final legacyDone = json['isDone'] == true;

    final parsedStatus = rawStatus is String
        ? EventStatus.values.firstWhere(
            (item) => item.name == rawStatus,
            orElse: () =>
                legacyDone ? EventStatus.completed : EventStatus.todo,
          )
        : (legacyDone ? EventStatus.completed : EventStatus.todo);

    return ScheduledEvent(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Celebration task',
      category: EventCategory.values.firstWhere(
        (cat) => cat.name == rawCategory,
        orElse: () => EventCategory.party,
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
      linkedBirthdayId:
          rawLinked is String && rawLinked.isNotEmpty ? rawLinked : null,
      helpers: rawHelpers is List<dynamic>
          ? rawHelpers
              .whereType<Map<String, dynamic>>()
              .map(EventHelper.fromJson)
              .toList()
          : const <EventHelper>[],
      notes: (json['notes'] as String?) ?? '',
      status: parsedStatus,
    );
  }
}
