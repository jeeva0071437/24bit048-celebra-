import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/app_constants.dart';
import '../models/activity_log_entry.dart';
import '../models/scheduled_event.dart';
import '../services/local_storage_service.dart';
import 'activity_log_controller.dart';

/// Filter pills for dated tasks and seasonal events.
enum EventFilter {
  all('All'),
  upcoming('Upcoming'),
  overdue('Overdue'),
  completed('Completed');

  const EventFilter(this.label);

  final String label;
}

/// State controller for dated rainwater tasks and seasonal events.
class ScheduledEventsController extends ChangeNotifier {
  ScheduledEventsController({this._storage, this._activityLog});

  final LocalStorageService? _storage;
  final ActivityLogController? _activityLog;
  final List<ScheduledEvent> _events = <ScheduledEvent>[];
  EventFilter _filter = EventFilter.all;

  List<ScheduledEvent> get events => List<ScheduledEvent>.unmodifiable(_events);

  EventFilter get filter => _filter;

  bool get isEmpty => _events.isEmpty;

  void setFilter(EventFilter filter) {
    if (_filter == filter) {
      return;
    }
    _filter = filter;
    notifyListeners();
  }

  List<ScheduledEvent> filteredEvents({DateTime? now}) {
    final reference = now ?? DateTime.now();
    final filtered = _events.where((event) {
      return switch (_filter) {
        EventFilter.all => true,
        EventFilter.upcoming => !event.isDone && event.daysUntil(reference) >= 0,
        EventFilter.overdue => event.isOverdue(reference),
        EventFilter.completed => event.isDone,
      };
    }).toList();

    filtered.sort((a, b) {
      if (a.isDone != b.isDone) {
        return a.isDone ? 1 : -1;
      }
      final dateCmp = a.dueDate.compareTo(b.dueDate);
      if (dateCmp != 0) {
        return dateCmp;
      }
      return b.priority.weight.compareTo(a.priority.weight);
    });
    return List<ScheduledEvent>.unmodifiable(filtered);
  }

  List<ScheduledEvent> eventsForCalculation(String calculationId) {
    final matched = _events
        .where((event) => event.linkedCalculationId == calculationId)
        .toList();
    matched.sort((a, b) {
      if (a.isDone != b.isDone) {
        return a.isDone ? 1 : -1;
      }
      final dateCmp = a.dueDate.compareTo(b.dueDate);
      if (dateCmp != 0) {
        return dateCmp;
      }
      return b.priority.weight.compareTo(a.priority.weight);
    });
    return List<ScheduledEvent>.unmodifiable(matched);
  }

  int upcomingCount({DateTime? now}) {
    final reference = now ?? DateTime.now();
    return _events
        .where((event) => !event.isDone && event.daysUntil(reference) >= 0)
        .length;
  }

  int overdueCount({DateTime? now}) {
    final reference = now ?? DateTime.now();
    return _events.where((event) => event.isOverdue(reference)).length;
  }

  int get completedCount => _events.where((event) => event.isDone).length;

  Future<void> load() async {
    final raw = _storage?.readString(AppConstants.eventsStorageKey);
    if (raw == null || raw.isEmpty) {
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List<dynamic>) {
        _events
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<String, dynamic>>()
                .map(ScheduledEvent.fromJson),
          );
        notifyListeners();
      }
    } on FormatException {
      _events.clear();
    }
  }

  Future<void> add(ScheduledEvent event) async {
    _events.add(event);
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.event,
      title: 'Added ${event.kind.label.toLowerCase()}',
      details: event.title,
    );
  }

  Future<void> update(ScheduledEvent updated) async {
    final index = _events.indexWhere((event) => event.id == updated.id);
    if (index == -1) {
      return;
    }
    _events[index] = updated;
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.event,
      title: 'Updated ${updated.kind.label.toLowerCase()}',
      details: updated.title,
    );
  }

  Future<void> toggleDone(String id) async {
    final index = _events.indexWhere((event) => event.id == id);
    if (index == -1) {
      return;
    }
    final existing = _events[index];
    _events[index] = existing.copyWith(isDone: !existing.isDone);
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.event,
      title: existing.isDone ? 'Reopened event' : 'Completed event',
      details: existing.title,
    );
  }

  Future<void> addHelper(
    String eventId, {
    required String name,
    required HelperRole role,
    RsvpStatus rsvp = RsvpStatus.pending,
  }) async {
    final trimmed = name.trim();
    final index = _events.indexWhere((event) => event.id == eventId);
    if (index == -1 || trimmed.isEmpty) {
      return;
    }
    final existing = _events[index];
    final helper = EventHelper(
      id: 'hlp_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
      role: role,
      rsvp: rsvp,
    );
    _events[index] = existing.copyWith(
      helpers: <EventHelper>[...existing.helpers, helper],
    );
    notifyListeners();
    await _persist();
  }

  Future<void> updateHelperRsvp(
    String eventId,
    String helperId,
    RsvpStatus rsvp,
  ) async {
    final index = _events.indexWhere((event) => event.id == eventId);
    if (index == -1) {
      return;
    }
    final existing = _events[index];
    final updatedHelpers = existing.helpers
        .map(
          (helper) => helper.id == helperId
              ? helper.copyWith(rsvp: rsvp)
              : helper,
        )
        .toList();
    _events[index] = existing.copyWith(helpers: updatedHelpers);
    notifyListeners();
    await _persist();
  }

  Future<void> removeHelper(String eventId, String helperId) async {
    final index = _events.indexWhere((event) => event.id == eventId);
    if (index == -1) {
      return;
    }
    final existing = _events[index];
    final updatedHelpers =
        existing.helpers.where((helper) => helper.id != helperId).toList();
    _events[index] = existing.copyWith(helpers: updatedHelpers);
    notifyListeners();
    await _persist();
  }

  Future<ScheduledEvent?> removeById(String id) async {
    final index = _events.indexWhere((event) => event.id == id);
    if (index == -1) {
      return null;
    }
    final removed = _events.removeAt(index);
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.event,
      title: 'Removed event',
      details: removed.title,
    );
    return removed;
  }

  Future<void> restore(ScheduledEvent event) async {
    if (_events.any((existing) => existing.id == event.id)) {
      return;
    }
    _events.add(event);
    notifyListeners();
    await _persist();
  }

  Future<void> loadSampleEvents({DateTime? now}) async {
    final anchor = now ?? DateTime.now();
    final today = DateTime(anchor.year, anchor.month, anchor.day);

    final samples = <ScheduledEvent>[
      ScheduledEvent(
        id: 'evt_gutter_overdue',
        title: 'Clear north roof gutter',
        category: EventCategory.cleaning,
        kind: EventKind.task,
        priority: EventPriority.high,
        linkedCalculationId: 'sample_main_roof',
        dueDate: today.subtract(const Duration(days: 3)),
        helpers: const <EventHelper>[
          EventHelper(
            id: 'hlp_asha',
            name: 'Asha',
            role: HelperRole.coordinator,
            rsvp: RsvpStatus.confirmed,
          ),
          EventHelper(
            id: 'hlp_ravi',
            name: 'Ravi',
            role: HelperRole.roof,
            rsvp: RsvpStatus.pending,
          ),
        ],
        notes: 'Check downspout elbow for trapped leaves.',
      ),
      ScheduledEvent(
        id: 'evt_diverter_soon',
        title: 'Flush first-flush valve',
        category: EventCategory.filter,
        kind: EventKind.task,
        priority: EventPriority.medium,
        linkedCalculationId: 'sample_main_roof',
        dueDate: today.add(const Duration(days: 5)),
        notes: 'Verify slow-drain cap clears properly.',
      ),
      ScheduledEvent(
        id: 'evt_monsoon_prep',
        title: 'Pre-monsoon seal inspection',
        category: EventCategory.seasonal,
        kind: EventKind.milestone,
        priority: EventPriority.high,
        linkedCalculationId: 'sample_garage',
        dueDate: today.add(const Duration(days: 22)),
        notes: 'Inspect tank lid gasket and mosquito mesh.',
      ),
      ScheduledEvent(
        id: 'evt_tank_done',
        title: 'Measure baseline tank level',
        category: EventCategory.inspection,
        kind: EventKind.task,
        priority: EventPriority.low,
        dueDate: today.subtract(const Duration(days: 1)),
        notes: 'Baseline recorded prior to seasonal rains.',
        isDone: true,
      ),
    ];

    final existingIds = _events.map((e) => e.id).toSet();
    final additions = samples.where((e) => !existingIds.contains(e.id));
    if (additions.isEmpty) {
      return;
    }
    _events.addAll(additions);
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final storage = _storage;
    if (storage == null) {
      return;
    }
    await storage.writeString(
      AppConstants.eventsStorageKey,
      jsonEncode(_events.map((event) => event.toJson()).toList()),
    );
  }
}
