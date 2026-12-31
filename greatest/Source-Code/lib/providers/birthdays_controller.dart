import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/app_constants.dart';
import '../models/activity_log_entry.dart';
import '../models/birthday_contact.dart';
import '../services/local_storage_service.dart';
import 'activity_log_controller.dart';

/// Sorting modes available in the searchable Birthday Directory.
enum BirthdaySortOption {
  soonest('Soonest birthday'),
  nameAsc('Name A–Z'),
  ageDesc('Turning oldest'),
  newest('Recently added');

  const BirthdaySortOption(this.label);

  final String label;
}

/// State controller for birthday contacts, filters, sorting, and KPIs.
class BirthdaysController extends ChangeNotifier {
  BirthdaysController({this._storage, this._activityLog});

  final LocalStorageService? _storage;
  final ActivityLogController? _activityLog;
  final List<BirthdayContact> _birthdays = <BirthdayContact>[];
  BirthdayCategory? _dashboardCategoryFilter;
  BirthdayCategory? _directoryCategoryFilter;
  bool _favoritesOnly = false;
  String _searchQuery = '';
  BirthdaySortOption _sortOption = BirthdaySortOption.soonest;

  List<BirthdayContact> get birthdays =>
      List<BirthdayContact>.unmodifiable(_birthdays);

  List<BirthdayContact> get favoriteBirthdays =>
      List<BirthdayContact>.unmodifiable(
        _birthdays.where((entry) => entry.isFavorite),
      );

  BirthdayCategory? get dashboardCategoryFilter => _dashboardCategoryFilter;

  BirthdayCategory? get directoryCategoryFilter => _directoryCategoryFilter;

  bool get favoritesOnly => _favoritesOnly;

  String get searchQuery => _searchQuery;

  BirthdaySortOption get sortOption => _sortOption;

  bool get isEmpty => _birthdays.isEmpty;

  BirthdayContact? findById(String id) {
    for (final entry in _birthdays) {
      if (entry.id == id) {
        return entry;
      }
    }
    return null;
  }

  List<BirthdayContact> sortedBySoonest({DateTime? now}) {
    final ref = now ?? DateTime.now();
    final filter = _dashboardCategoryFilter;
    final items = filter == null
        ? List<BirthdayContact>.from(_birthdays)
        : _birthdays.where((entry) => entry.category == filter).toList();
    items.sort(
      (a, b) => a
          .daysUntilNextBirthday(ref)
          .compareTo(b.daysUntilNextBirthday(ref)),
    );
    return List<BirthdayContact>.unmodifiable(items);
  }

  List<BirthdayContact> directoryBirthdays({DateTime? now}) {
    final ref = now ?? DateTime.now();
    final normalizedQuery = _searchQuery.trim().toLowerCase();
    final filter = _directoryCategoryFilter;

    final items = _birthdays.where((entry) {
      if (_favoritesOnly && !entry.isFavorite) {
        return false;
      }
      if (filter != null && entry.category != filter) {
        return false;
      }
      if (normalizedQuery.isEmpty) {
        return true;
      }
      return entry.name.toLowerCase().contains(normalizedQuery) ||
          entry.category.label.toLowerCase().contains(normalizedQuery) ||
          entry.giftIdeas.toLowerCase().contains(normalizedQuery) ||
          entry.notes.toLowerCase().contains(normalizedQuery);
    }).toList();

    switch (_sortOption) {
      case BirthdaySortOption.soonest:
        items.sort(
          (a, b) => a
              .daysUntilNextBirthday(ref)
              .compareTo(b.daysUntilNextBirthday(ref)),
        );
      case BirthdaySortOption.nameAsc:
        items.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case BirthdaySortOption.ageDesc:
        items.sort(
          (a, b) => b.turningAge(ref).compareTo(a.turningAge(ref)),
        );
      case BirthdaySortOption.newest:
        items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return List<BirthdayContact>.unmodifiable(items);
  }

  List<BirthdayContact> upcomingBirthdays({DateTime? now, int limit = 5}) {
    final list = sortedBySoonest(now: now);
    if (list.length <= limit) {
      return list;
    }
    return List<BirthdayContact>.unmodifiable(list.take(limit));
  }

  int filteredCount({DateTime? now}) => sortedBySoonest(now: now).length;

  int thisMonthCount({DateTime? now}) {
    final ref = now ?? DateTime.now();
    return sortedBySoonest(now: ref)
        .where((b) => b.birthDate.month == ref.month)
        .length;
  }

  int dueSoonCount({DateTime? now, int withinDays = 14}) {
    final ref = now ?? DateTime.now();
    return sortedBySoonest(now: ref)
        .where((b) => b.isDueSoon(ref, withinDays: withinDays))
        .length;
  }

  int favoritesCount({DateTime? now}) =>
      sortedBySoonest(now: now).where((b) => b.isFavorite).length;

  void setDashboardCategoryFilter(BirthdayCategory? category) {
    if (_dashboardCategoryFilter == category) {
      return;
    }
    _dashboardCategoryFilter = category;
    notifyListeners();
  }

  void setDirectoryCategoryFilter(BirthdayCategory? category) {
    if (_directoryCategoryFilter == category) {
      return;
    }
    _directoryCategoryFilter = category;
    notifyListeners();
  }

  void setFavoritesOnly(bool value) {
    if (_favoritesOnly == value) {
      return;
    }
    _favoritesOnly = value;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) {
      return;
    }
    _searchQuery = query;
    notifyListeners();
  }

  void setSortOption(BirthdaySortOption option) {
    if (_sortOption == option) {
      return;
    }
    _sortOption = option;
    notifyListeners();
  }

  void resetDirectoryFilters() {
    if (_searchQuery.isEmpty &&
        _directoryCategoryFilter == null &&
        !_favoritesOnly &&
        _sortOption == BirthdaySortOption.soonest) {
      return;
    }
    _searchQuery = '';
    _directoryCategoryFilter = null;
    _favoritesOnly = false;
    _sortOption = BirthdaySortOption.soonest;
    notifyListeners();
  }

  Future<void> load() async {
    final raw = _storage?.readString(AppConstants.birthdaysStorageKey);
    if (raw == null || raw.isEmpty) {
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List<dynamic>) {
        _birthdays
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<String, dynamic>>()
                .map(BirthdayContact.fromJson),
          );
        notifyListeners();
      }
    } on FormatException {
      _birthdays.clear();
    }
  }

  Future<void> add(BirthdayContact birthday) async {
    _birthdays.insert(0, birthday);
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.birthday,
      title: 'Added birthday',
      details: birthday.name,
    );
  }

  Future<void> updateBirthday(BirthdayContact updated) async {
    await _replace(updated);
    await _activityLog?.record(
      category: ActivityCategory.birthday,
      title: 'Updated birthday',
      details: updated.name,
    );
  }

  Future<void> restore(BirthdayContact birthday) async {
    if (_birthdays.any((entry) => entry.id == birthday.id)) {
      return;
    }
    _birthdays.insert(0, birthday);
    notifyListeners();
    await _persist();
  }

  Future<void> updateNotes(String id, String notes) async {
    final existing = findById(id);
    if (existing == null) {
      return;
    }
    await _replace(existing.copyWith(notes: notes.trim()));
  }

  Future<void> updateGiftIdeas(String id, String giftIdeas) async {
    final existing = findById(id);
    if (existing == null) {
      return;
    }
    await _replace(existing.copyWith(giftIdeas: giftIdeas.trim()));
  }

  Future<void> addReminder(String id, String title) async {
    final trimmed = title.trim();
    final existing = findById(id);
    if (existing == null || trimmed.isEmpty) {
      return;
    }
    final reminder = BirthdayReminder(
      id: 'rem_${DateTime.now().microsecondsSinceEpoch}',
      title: trimmed,
    );
    await _replace(
      existing.copyWith(
        reminders: <BirthdayReminder>[...existing.reminders, reminder],
      ),
    );
  }

  Future<void> toggleReminder(String id, String reminderId) async {
    final existing = findById(id);
    if (existing == null) {
      return;
    }
    final updated = existing.reminders
        .map(
          (item) => item.id == reminderId
              ? item.copyWith(isDone: !item.isDone)
              : item,
        )
        .toList();
    await _replace(existing.copyWith(reminders: updated));
  }

  Future<void> removeReminder(String id, String reminderId) async {
    final existing = findById(id);
    if (existing == null) {
      return;
    }
    final updated =
        existing.reminders.where((item) => item.id != reminderId).toList();
    await _replace(existing.copyWith(reminders: updated));
  }

  Future<void> toggleMilestone(String id, String milestoneId) async {
    final existing = findById(id);
    if (existing == null) {
      return;
    }
    final next = List<String>.from(existing.completedMilestoneIds);
    if (!next.remove(milestoneId)) {
      next.add(milestoneId);
    }
    await _replace(existing.copyWith(completedMilestoneIds: next));
  }

  Future<void> toggleFavorite(String id) async {
    final existing = findById(id);
    if (existing == null) {
      return;
    }
    await _replace(existing.copyWith(isFavorite: !existing.isFavorite));
  }

  Future<BirthdayContact?> removeById(String id) async {
    final index = _birthdays.indexWhere((entry) => entry.id == id);
    if (index == -1) {
      return null;
    }
    final removed = _birthdays.removeAt(index);
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.birthday,
      title: 'Removed birthday',
      details: removed.name,
    );
    return removed;
  }

  Future<void> clearAll() async {
    if (_birthdays.isEmpty) {
      return;
    }
    _birthdays.clear();
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.birthday,
      title: 'Cleared all birthdays',
    );
  }

  Future<void> replaceAll(List<BirthdayContact> items) async {
    _birthdays
      ..clear()
      ..addAll(items);
    notifyListeners();
    await _persist();
  }

  Future<void> loadSampleBirthdays({DateTime? now}) async {
    final anchor = now ?? DateTime.now();
    final today = DateTime(anchor.year, anchor.month, anchor.day);

    final samples = <BirthdayContact>[
      BirthdayContact(
        id: 'bday_asha',
        name: 'Asha Patel',
        birthDate: DateTime(1996, today.add(const Duration(days: 3)).month,
            today.add(const Duration(days: 3)).day),
        category: BirthdayCategory.family,
        createdAt: anchor.subtract(const Duration(hours: 2)),
        giftIdeas: 'Handwritten photo album, ceramic tea mug',
        notes: 'Loves mango cheesecake and acoustic playlists.',
        reminders: const <BirthdayReminder>[
          BirthdayReminder(id: 'rem_asha_1', title: 'Order mango cheesecake'),
          BirthdayReminder(
            id: 'rem_asha_2',
            title: 'Wrap ceramic mug',
            isDone: true,
          ),
        ],
        completedMilestoneIds: const <String>['gift_picked', 'card_written'],
        isFavorite: true,
      ),
      BirthdayContact(
        id: 'bday_ravi',
        name: 'Ravi Menon',
        birthDate: DateTime(1992, today.add(const Duration(days: 11)).month,
            today.add(const Duration(days: 11)).day),
        category: BirthdayCategory.friends,
        createdAt: anchor.subtract(const Duration(days: 1)),
        giftIdeas: 'Board game expansion, pour-over coffee kit',
        notes: 'Host board game night on Saturday.',
        completedMilestoneIds: const <String>['gift_picked'],
      ),
      BirthdayContact(
        id: 'bday_meera',
        name: 'Meera Nair',
        birthDate: DateTime(1989, today.add(const Duration(days: 26)).month,
            today.add(const Duration(days: 26)).day),
        category: BirthdayCategory.vip,
        createdAt: anchor.subtract(const Duration(days: 3)),
        giftIdeas: 'Botanical garden pass, silk scarf',
        notes: 'Milestone celebration with close family.',
        isFavorite: true,
      ),
      BirthdayContact(
        id: 'bday_karthik',
        name: 'Karthik Rao',
        birthDate: DateTime(1994, today.add(const Duration(days: 45)).month,
            today.add(const Duration(days: 45)).day),
        category: BirthdayCategory.work,
        createdAt: anchor.subtract(const Duration(days: 5)),
        giftIdeas: 'Desk plant, team greeting card',
        notes: 'Team coffee break surprise at 4 PM.',
      ),
    ];

    final existingIds = _birthdays.map((entry) => entry.id).toSet();
    final additions = samples.where((item) => !existingIds.contains(item.id));
    if (additions.isEmpty) {
      return;
    }
    _birthdays.insertAll(0, additions);
    notifyListeners();
    await _persist();
  }

  Future<void> _replace(BirthdayContact updated) async {
    final index = _birthdays.indexWhere((entry) => entry.id == updated.id);
    if (index == -1) {
      return;
    }
    _birthdays[index] = updated;
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final storage = _storage;
    if (storage == null) {
      return;
    }
    await storage.writeString(
      AppConstants.birthdaysStorageKey,
      jsonEncode(_birthdays.map((entry) => entry.toJson()).toList()),
    );
  }
}
