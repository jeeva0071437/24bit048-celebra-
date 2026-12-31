import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/app_constants.dart';
import '../models/activity_log_entry.dart';
import '../models/guide_topic.dart';
import '../services/celebration_content_service.dart';
import '../services/local_storage_service.dart';
import 'activity_log_controller.dart';

/// State controller for reusable celebration checklists with local persistence.
class ChecklistController extends ChangeNotifier {
  ChecklistController({this._storage, this._activityLog});

  final LocalStorageService? _storage;
  final ActivityLogController? _activityLog;
  final Set<String> _completedIds = <String>{};
  final List<ChecklistItem> _customItems = <ChecklistItem>[];
  String? _selectedPhase;

  Set<String> get completedIds => Set<String>.unmodifiable(_completedIds);

  String? get selectedPhase => _selectedPhase;

  List<ChecklistItem> get customItems =>
      List<ChecklistItem>.unmodifiable(_customItems);

  List<ChecklistItem> get allItems => List<ChecklistItem>.unmodifiable(
        <ChecklistItem>[
          ...CelebrationContentService.defaultChecklist,
          ..._customItems,
        ],
      );

  List<ChecklistItem> get visibleItems {
    final phase = _selectedPhase;
    if (phase == null) {
      return allItems;
    }
    return List<ChecklistItem>.unmodifiable(
      allItems.where((item) => item.season == phase),
    );
  }

  int get completedVisibleCount =>
      visibleItems.where((item) => _completedIds.contains(item.id)).length;

  int get totalVisibleCount => visibleItems.length;

  bool isCompleted(String itemId) => _completedIds.contains(itemId);

  bool isCustom(String itemId) =>
      _customItems.any((item) => item.id == itemId);

  void setPhase(String? phase) {
    if (_selectedPhase == phase) {
      return;
    }
    _selectedPhase = phase;
    notifyListeners();
  }

  Future<void> load() async {
    final raw = _storage?.readString(AppConstants.checklistStorageKey);
    if (raw == null || raw.isEmpty) {
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final rawCompleted = decoded['completedIds'];
        final rawCustom = decoded['customItems'];

        _completedIds
          ..clear()
          ..addAll(
            rawCompleted is List<dynamic>
                ? rawCompleted.whereType<String>()
                : const <String>[],
          );

        _customItems
          ..clear()
          ..addAll(
            rawCustom is List<dynamic>
                ? rawCustom
                    .whereType<Map<String, dynamic>>()
                    .map(
                      (json) => ChecklistItem(
                        id: (json['id'] as String?) ?? '',
                        title: (json['title'] as String?) ?? '',
                        season: (json['season'] as String?) ?? 'Party Prep',
                        description: (json['description'] as String?) ?? '',
                      ),
                    )
                    .where((item) => item.id.isNotEmpty && item.title.isNotEmpty)
                : const <ChecklistItem>[],
          );
        notifyListeners();
      }
    } on FormatException {
      _completedIds.clear();
      _customItems.clear();
    }
  }

  Future<void> toggle(String itemId) async {
    if (!_completedIds.add(itemId)) {
      _completedIds.remove(itemId);
    }
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.checklist,
      title: _completedIds.contains(itemId)
          ? 'Completed celebration task'
          : 'Unchecked celebration task',
      details: itemId,
    );
  }

  Future<void> addCustomItem(String title, {String? phase}) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final targetPhase =
        phase ?? _selectedPhase ?? CelebrationContentService.checklistPhases.first;
    _customItems.add(
      ChecklistItem(
        id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
        title: trimmed,
        season: targetPhase,
        description: 'Custom reusable celebration item',
      ),
    );
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.checklist,
      title: 'Added checklist item',
      details: '$trimmed ($targetPhase)',
    );
  }

  Future<void> removeCustomItem(String itemId) async {
    final before = _customItems.length;
    _customItems.removeWhere((item) => item.id == itemId);
    _completedIds.remove(itemId);
    if (_customItems.length == before) {
      return;
    }
    notifyListeners();
    await _persist();
  }

  /// Unchecks the visible checklist items so the template can be reused.
  Future<void> resetVisible() async {
    final idsToReset = visibleItems.map((item) => item.id).toSet();
    final before = _completedIds.length;
    _completedIds.removeWhere(idsToReset.contains);
    if (_completedIds.length == before) {
      return;
    }
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.checklist,
      title: 'Reset celebration checklist',
      details: _selectedPhase ?? 'All phases',
    );
  }

  Future<void> replaceAll({
    required Set<String> completedIds,
    required List<ChecklistItem> customItems,
  }) async {
    _completedIds
      ..clear()
      ..addAll(completedIds);
    _customItems
      ..clear()
      ..addAll(customItems);
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final storage = _storage;
    if (storage == null) {
      return;
    }
    final payload = <String, dynamic>{
      'completedIds': _completedIds.toList(),
      'customItems': _customItems
          .map(
            (item) => <String, dynamic>{
              'id': item.id,
              'title': item.title,
              'season': item.season,
              'description': item.description,
            },
          )
          .toList(),
    };
    await storage.writeString(
      AppConstants.checklistStorageKey,
      jsonEncode(payload),
    );
  }
}
