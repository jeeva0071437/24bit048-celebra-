import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/app_constants.dart';
import '../models/activity_log_entry.dart';
import '../services/local_storage_service.dart';

/// State controller for the offline timestamped activity log.
class ActivityLogController extends ChangeNotifier {
  ActivityLogController({this._storage});

  final LocalStorageService? _storage;
  final List<ActivityLogEntry> _entries = <ActivityLogEntry>[];
  ActivityCategory? _selectedCategory;

  List<ActivityLogEntry> get entries =>
      List<ActivityLogEntry>.unmodifiable(_entries);

  ActivityCategory? get selectedCategory => _selectedCategory;

  bool get isEmpty => _entries.isEmpty;

  List<ActivityLogEntry> get filteredEntries {
    final filter = _selectedCategory;
    if (filter == null) {
      return entries;
    }
    return List<ActivityLogEntry>.unmodifiable(
      _entries.where((entry) => entry.category == filter),
    );
  }

  void setCategory(ActivityCategory? category) {
    if (_selectedCategory == category) {
      return;
    }
    _selectedCategory = category;
    notifyListeners();
  }

  Future<void> load() async {
    final raw = _storage?.readString(AppConstants.activityLogStorageKey);
    if (raw == null || raw.isEmpty) {
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List<dynamic>) {
        _entries
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<String, dynamic>>()
                .map(ActivityLogEntry.fromJson),
          );
        _entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        if (_entries.length > AppConstants.maxActivityLogEntries) {
          _entries.removeRange(
            AppConstants.maxActivityLogEntries,
            _entries.length,
          );
        }
        notifyListeners();
      }
    } on FormatException {
      _entries.clear();
    }
  }

  Future<void> record({
    required ActivityCategory category,
    required String title,
    String details = '',
    DateTime? timestamp,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final now = timestamp ?? DateTime.now();
    final entry = ActivityLogEntry(
      id: 'log_${now.microsecondsSinceEpoch}_${_entries.length}',
      category: category,
      title: trimmed,
      details: details.trim(),
      timestamp: now,
    );
    _entries.insert(0, entry);
    if (_entries.length > AppConstants.maxActivityLogEntries) {
      _entries.removeRange(
        AppConstants.maxActivityLogEntries,
        _entries.length,
      );
    }
    notifyListeners();
    await _persist();
  }

  Future<void> clearAll() async {
    if (_entries.isEmpty) {
      return;
    }
    _entries.clear();
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final storage = _storage;
    if (storage == null) {
      return;
    }
    await storage.writeString(
      AppConstants.activityLogStorageKey,
      jsonEncode(_entries.map((entry) => entry.toJson()).toList()),
    );
  }
}
