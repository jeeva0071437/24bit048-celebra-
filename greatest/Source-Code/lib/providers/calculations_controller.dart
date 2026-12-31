import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/app_constants.dart';
import '../models/harvest_calculation.dart';
import '../services/local_storage_service.dart';
import '../services/rainwater_calculator_service.dart';

/// State controller for saved rainwater calculations, filters, and dashboard KPIs.
class CalculationsController extends ChangeNotifier {
  CalculationsController({this._storage});

  final LocalStorageService? _storage;
  final List<HarvestCalculation> _calculations = <HarvestCalculation>[];
  RoofType? _selectedRoofFilter;

  List<HarvestCalculation> get calculations =>
      List<HarvestCalculation>.unmodifiable(_calculations);

  RoofType? get selectedRoofFilter => _selectedRoofFilter;

  bool get isEmpty => _calculations.isEmpty;

  List<HarvestCalculation> get filteredCalculations {
    final filter = _selectedRoofFilter;
    final items = filter == null
        ? _calculations
        : _calculations.where((entry) => entry.roofType == filter).toList();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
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
  }

  Future<HarvestCalculation?> removeById(String id) async {
    final index = _calculations.indexWhere((entry) => entry.id == id);
    if (index == -1) {
      return null;
    }
    final removed = _calculations.removeAt(index);
    notifyListeners();
    await _persist();
    return removed;
  }

  Future<void> clearAll() async {
    if (_calculations.isEmpty) {
      return;
    }
    _calculations.clear();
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
    );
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
