import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/app_constants.dart';
import '../models/activity_log_entry.dart';
import '../models/harvest_calculation.dart';
import '../services/local_storage_service.dart';
import '../services/rainwater_calculator_service.dart';
import 'activity_log_controller.dart';

/// Sorting modes available in the searchable History directory.
enum CalculationSortOption {
  newest('Newest first'),
  oldest('Oldest first'),
  highestYield('Highest yield'),
  largestTank('Largest tank'),
  nameAsc('Name A–Z');

  const CalculationSortOption(this.label);

  final String label;
}

/// State controller for saved rainwater calculations, filters, sorting, and KPIs.
class CalculationsController extends ChangeNotifier {
  CalculationsController({this._storage, this._activityLog});

  final LocalStorageService? _storage;
  final ActivityLogController? _activityLog;
  final List<HarvestCalculation> _calculations = <HarvestCalculation>[];
  RoofType? _selectedRoofFilter;
  RoofType? _directoryRoofFilter;
  bool _favoritesOnly = false;
  String _searchQuery = '';
  CalculationSortOption _sortOption = CalculationSortOption.newest;

  List<HarvestCalculation> get calculations =>
      List<HarvestCalculation>.unmodifiable(_calculations);

  List<HarvestCalculation> get favoriteCalculations =>
      List<HarvestCalculation>.unmodifiable(
        _calculations.where((entry) => entry.isFavorite),
      );

  RoofType? get selectedRoofFilter => _selectedRoofFilter;

  RoofType? get directoryRoofFilter => _directoryRoofFilter;

  bool get favoritesOnly => _favoritesOnly;

  String get searchQuery => _searchQuery;

  CalculationSortOption get sortOption => _sortOption;

  bool get isEmpty => _calculations.isEmpty;

  HarvestCalculation? findById(String id) {
    for (final entry in _calculations) {
      if (entry.id == id) {
        return entry;
      }
    }
    return null;
  }

  List<HarvestCalculation> get filteredCalculations {
    final filter = _selectedRoofFilter;
    final items = filter == null
        ? List<HarvestCalculation>.from(_calculations)
        : _calculations.where((entry) => entry.roofType == filter).toList();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List<HarvestCalculation>.unmodifiable(items);
  }

  /// Calculations filtered by directory search, roof category, and sort order.
  List<HarvestCalculation> get directoryCalculations {
    final normalizedQuery = _searchQuery.trim().toLowerCase();
    final filter = _directoryRoofFilter;

    final items = _calculations.where((entry) {
      if (_favoritesOnly && !entry.isFavorite) {
        return false;
      }
      if (filter != null && entry.roofType != filter) {
        return false;
      }
      if (normalizedQuery.isEmpty) {
        return true;
      }
      return entry.label.toLowerCase().contains(normalizedQuery) ||
          entry.roofType.label.toLowerCase().contains(normalizedQuery) ||
          entry.rainfallPeriod.label.toLowerCase().contains(normalizedQuery);
    }).toList();

    switch (_sortOption) {
      case CalculationSortOption.newest:
        items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case CalculationSortOption.oldest:
        items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case CalculationSortOption.highestYield:
        items.sort(
          (a, b) => b.harvestableLiters.compareTo(a.harvestableLiters),
        );
      case CalculationSortOption.largestTank:
        items.sort(
          (a, b) => b.recommendedTankLiters.compareTo(a.recommendedTankLiters),
        );
      case CalculationSortOption.nameAsc:
        items.sort(
          (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
        );
    }

    return List<HarvestCalculation>.unmodifiable(items);
  }

  List<HarvestCalculation> recentCalculations({int limit = 5}) {
    final filtered = filteredCalculations;
    if (filtered.length <= limit) {
      return filtered;
    }
    return List<HarvestCalculation>.unmodifiable(filtered.take(limit));
  }

  int get filteredCount => filteredCalculations.length;

  double get totalYieldLiters => filteredCalculations.fold<double>(
        0,
        (sum, entry) => sum + entry.harvestableLiters,
      );

  int get largestTankLiters => filteredCalculations.fold<int>(
        0,
        (maxTank, entry) => entry.recommendedTankLiters > maxTank
            ? entry.recommendedTankLiters
            : maxTank,
      );

  double get averageYieldLiters {
    final count = filteredCount;
    if (count == 0) {
      return 0;
    }
    return totalYieldLiters / count;
  }

  double? get averageSupplyDays {
    final withDays = filteredCalculations
        .where((entry) => entry.estimatedSupplyDays != null)
        .toList();
    if (withDays.isEmpty) {
      return null;
    }
    final totalDays = withDays.fold<double>(
      0,
      (sum, entry) => sum + entry.estimatedSupplyDays!,
    );
    return totalDays / withDays.length;
  }

  void setRoofFilter(RoofType? roofType) {
    if (_selectedRoofFilter == roofType) {
      return;
    }
    _selectedRoofFilter = roofType;
    notifyListeners();
  }

  void setDirectoryRoofFilter(RoofType? roofType) {
    if (_directoryRoofFilter == roofType) {
      return;
    }
    _directoryRoofFilter = roofType;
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

  void setSortOption(CalculationSortOption option) {
    if (_sortOption == option) {
      return;
    }
    _sortOption = option;
    notifyListeners();
  }

  void resetDirectoryFilters() {
    if (_searchQuery.isEmpty &&
        _directoryRoofFilter == null &&
        !_favoritesOnly &&
        _sortOption == CalculationSortOption.newest) {
      return;
    }
    _searchQuery = '';
    _directoryRoofFilter = null;
    _favoritesOnly = false;
    _sortOption = CalculationSortOption.newest;
    notifyListeners();
  }

  Future<void> load() async {
    final raw = _storage?.readString(AppConstants.calculationsStorageKey);
    if (raw == null || raw.isEmpty) {
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List<dynamic>) {
        _calculations
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<String, dynamic>>()
                .map(HarvestCalculation.fromJson),
          );
        notifyListeners();
      }
    } on FormatException {
      _calculations.clear();
    }
  }

  Future<void> add(HarvestCalculation calculation) async {
    _calculations.insert(0, calculation);
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.calculation,
      title: 'Saved estimate',
      details: calculation.label,
    );
  }

  Future<void> updateCalculation(HarvestCalculation updated) async {
    await _replace(updated);
    await _activityLog?.record(
      category: ActivityCategory.calculation,
      title: 'Updated estimate',
      details: updated.label,
    );
  }

  Future<void> restore(HarvestCalculation calculation) async {
    if (_calculations.any((entry) => entry.id == calculation.id)) {
      return;
    }
    _calculations.insert(0, calculation);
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

  Future<void> addReminder(String id, String title) async {
    final trimmed = title.trim();
    final existing = findById(id);
    if (existing == null || trimmed.isEmpty) {
      return;
    }
    final reminder = EstimateReminder(
      id: 'rem_${DateTime.now().microsecondsSinceEpoch}',
      title: trimmed,
    );
    await _replace(
      existing.copyWith(
        reminders: <EstimateReminder>[...existing.reminders, reminder],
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

  Future<HarvestCalculation?> removeById(String id) async {
    final index = _calculations.indexWhere((entry) => entry.id == id);
    if (index == -1) {
      return null;
    }
    final removed = _calculations.removeAt(index);
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.calculation,
      title: 'Deleted estimate',
      details: removed.label,
    );
    return removed;
  }

  Future<void> clearAll() async {
    if (_calculations.isEmpty) {
      return;
    }
    _calculations.clear();
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.calculation,
      title: 'Cleared all estimates',
    );
  }

  Future<void> replaceAll(List<HarvestCalculation> items) async {
    _calculations
      ..clear()
      ..addAll(items);
    notifyListeners();
    await _persist();
  }

  /// Adds representative household estimates so users can explore filters and KPIs.
  Future<void> loadSampleEstimates({DateTime? now}) async {
    final anchor = now ?? DateTime.now();
    final samples = <HarvestCalculation>[
      _buildSample(
        id: 'sample_main_roof',
        label: 'Main house roof',
        createdAt: anchor.subtract(const Duration(hours: 3)),
        roofAreaSqMeters: 120,
        rainfallMm: 140,
        period: RainfallPeriod.monthly,
        roofType: RoofType.metal,
        applyFirstFlush: true,
        householdSize: 4,
        dailyLitersPerPerson: 135,
        notes: 'Check south gutter slope before peak rain.',
        reminders: const <EstimateReminder>[
          EstimateReminder(
            id: 'rem_sample_1',
            title: 'Clean leaf guard mesh',
          ),
          EstimateReminder(
            id: 'rem_sample_2',
            title: 'Flush diverter valve',
            isDone: true,
          ),
        ],
        completedMilestoneIds: const <String>['measured', 'tank_selected'],
        isFavorite: true,
      ),
      _buildSample(
        id: 'sample_garage',
        label: 'Terrace & garage slab',
        createdAt: anchor.subtract(const Duration(days: 2)),
        roofAreaSqMeters: 68,
        rainfallMm: 110,
        period: RainfallPeriod.monthly,
        roofType: RoofType.concrete,
        applyFirstFlush: true,
        householdSize: 4,
        dailyLitersPerPerson: 135,
        notes: 'Route overflow pipe toward garden recharge pit.',
        completedMilestoneIds: const <String>['measured'],
      ),
      _buildSample(
        id: 'sample_porch',
        label: 'Back patio clay tile',
        createdAt: anchor.subtract(const Duration(days: 6)),
        roofAreaSqMeters: 42,
        rainfallMm: 95,
        period: RainfallPeriod.monthly,
        roofType: RoofType.tile,
        applyFirstFlush: false,
        householdSize: 2,
        dailyLitersPerPerson: 110,
      ),
      _buildSample(
        id: 'sample_shed',
        label: 'Garden shed shingle',
        createdAt: anchor.subtract(const Duration(days: 11)),
        roofAreaSqMeters: 28,
        rainfallMm: 85,
        period: RainfallPeriod.monthly,
        roofType: RoofType.shingle,
        applyFirstFlush: false,
      ),
    ];

    final existingIds = _calculations.map((entry) => entry.id).toSet();
    final additions = samples.where((item) => !existingIds.contains(item.id));
    if (additions.isEmpty) {
      return;
    }
    _calculations.insertAll(0, additions);
    notifyListeners();
    await _persist();
  }

  HarvestCalculation _buildSample({
    required String id,
    required String label,
    required DateTime createdAt,
    required double roofAreaSqMeters,
    required double rainfallMm,
    required RainfallPeriod period,
    required RoofType roofType,
    required bool applyFirstFlush,
    int? householdSize,
    double? dailyLitersPerPerson,
    String notes = '',
    List<EstimateReminder> reminders = const <EstimateReminder>[],
    List<String> completedMilestoneIds = const <String>[],
    bool isFavorite = false,
  }) {
    final harvestable = RainwaterCalculatorService.estimateHarvestableLiters(
      roofAreaSqMeters: roofAreaSqMeters,
      rainfallMm: rainfallMm,
      roofType: roofType,
      applyFirstFlush: applyFirstFlush,
    );
    final firstFlush = applyFirstFlush
        ? roofAreaSqMeters * AppConstants.defaultFirstFlushMmPerEvent
        : 0.0;
    final supplyDays = (householdSize != null &&
            householdSize > 0 &&
            dailyLitersPerPerson != null &&
            dailyLitersPerPerson > 0)
        ? harvestable / (householdSize * dailyLitersPerPerson)
        : null;

    return HarvestCalculation(
      id: id,
      label: label,
      createdAt: createdAt,
      roofAreaSqMeters: roofAreaSqMeters,
      rainfallMm: rainfallMm,
      rainfallPeriod: period,
      roofType: roofType,
      applyFirstFlush: applyFirstFlush,
      householdSize: householdSize,
      dailyLitersPerPerson: dailyLitersPerPerson,
      harvestableLiters: harvestable,
      recommendedTankLiters:
          RainwaterCalculatorService.recommendTankLiters(harvestable),
      firstFlushLiters: firstFlush,
      estimatedSupplyDays: supplyDays,
      notes: notes,
      reminders: reminders,
      completedMilestoneIds: completedMilestoneIds,
      isFavorite: isFavorite,
    );
  }

  Future<void> _replace(HarvestCalculation updated) async {
    final index = _calculations.indexWhere((entry) => entry.id == updated.id);
    if (index == -1) {
      return;
    }
    _calculations[index] = updated;
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final storage = _storage;
    if (storage == null) {
      return;
    }
    await storage.writeString(
      AppConstants.calculationsStorageKey,
      jsonEncode(_calculations.map((entry) => entry.toJson()).toList()),
    );
  }
}
