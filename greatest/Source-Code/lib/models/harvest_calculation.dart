/// Preferred measurement unit system.
enum UnitSystem {
  metric('Metric (m², mm, L)'),
  imperial('Imperial (ft², in, gal)');

  const UnitSystem(this.label);

  final String label;
}

/// Rainfall depth timeframe used in an estimate.
enum RainfallPeriod {
  monthly('Monthly'),
  annual('Annual');

  const RainfallPeriod(this.label);

  final String label;
}

/// Roof material and its standard rainwater runoff coefficient.
enum RoofType {
  metal('Metal / Sheet', 0.90),
  concrete('Concrete / RCC', 0.80),
  tile('Clay / Tile', 0.75),
  shingle('Asphalt Shingle', 0.70);

  const RoofType(this.label, this.runoffCoefficient);

  final String label;
  final double runoffCoefficient;
}

/// Follow-up maintenance reminder attached to a saved estimate.
class EstimateReminder {
  const EstimateReminder({
    required this.id,
    required this.title,
    this.isDone = false,
  });

  final String id;
  final String title;
  final bool isDone;

  EstimateReminder copyWith({
    String? id,
    String? title,
    bool? isDone,
  }) {
    return EstimateReminder(
      id: id ?? this.id,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'isDone': isDone,
    };
  }

  factory EstimateReminder.fromJson(Map<String, dynamic> json) {
    return EstimateReminder(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      isDone: json['isDone'] == true,
    );
  }
}

/// Immutable canonical rainwater calculation record (stored in metric units).
class HarvestCalculation {
  const HarvestCalculation({
    required this.id,
    required this.label,
    required this.createdAt,
    required this.roofAreaSqMeters,
    required this.rainfallMm,
    required this.rainfallPeriod,
    required this.roofType,
    required this.applyFirstFlush,
    this.householdSize,
    this.dailyLitersPerPerson,
    required this.harvestableLiters,
    required this.recommendedTankLiters,
    required this.firstFlushLiters,
    this.estimatedSupplyDays,
    this.notes = '',
    this.reminders = const <EstimateReminder>[],
    this.completedMilestoneIds = const <String>[],
    this.isFavorite = false,
  });

  final String id;
  final String label;
  final DateTime createdAt;
  final double roofAreaSqMeters;
  final double rainfallMm;
  final RainfallPeriod rainfallPeriod;
  final RoofType roofType;
  final bool applyFirstFlush;
  final int? householdSize;
  final double? dailyLitersPerPerson;
  final double harvestableLiters;
  final int recommendedTankLiters;
  final double firstFlushLiters;
  final double? estimatedSupplyDays;
  final String notes;
  final List<EstimateReminder> reminders;
  final List<String> completedMilestoneIds;
  final bool isFavorite;

  HarvestCalculation copyWith({
    String? id,
    String? label,
    DateTime? createdAt,
    double? roofAreaSqMeters,
    double? rainfallMm,
    RainfallPeriod? rainfallPeriod,
    RoofType? roofType,
    bool? applyFirstFlush,
    int? householdSize,
    double? dailyLitersPerPerson,
    double? harvestableLiters,
    int? recommendedTankLiters,
    double? firstFlushLiters,
    double? estimatedSupplyDays,
    String? notes,
    List<EstimateReminder>? reminders,
    List<String>? completedMilestoneIds,
    bool? isFavorite,
  }) {
    return HarvestCalculation(
      id: id ?? this.id,
      label: label ?? this.label,
      createdAt: createdAt ?? this.createdAt,
      roofAreaSqMeters: roofAreaSqMeters ?? this.roofAreaSqMeters,
      rainfallMm: rainfallMm ?? this.rainfallMm,
      rainfallPeriod: rainfallPeriod ?? this.rainfallPeriod,
      roofType: roofType ?? this.roofType,
      applyFirstFlush: applyFirstFlush ?? this.applyFirstFlush,
      householdSize: householdSize ?? this.householdSize,
      dailyLitersPerPerson: dailyLitersPerPerson ?? this.dailyLitersPerPerson,
      harvestableLiters: harvestableLiters ?? this.harvestableLiters,
      recommendedTankLiters:
          recommendedTankLiters ?? this.recommendedTankLiters,
      firstFlushLiters: firstFlushLiters ?? this.firstFlushLiters,
      estimatedSupplyDays: estimatedSupplyDays ?? this.estimatedSupplyDays,
      notes: notes ?? this.notes,
      reminders: reminders ?? this.reminders,
      completedMilestoneIds:
          completedMilestoneIds ?? this.completedMilestoneIds,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'label': label,
      'createdAt': createdAt.toIso8601String(),
      'roofAreaSqMeters': roofAreaSqMeters,
      'rainfallMm': rainfallMm,
      'rainfallPeriod': rainfallPeriod.name,
      'roofType': roofType.name,
      'applyFirstFlush': applyFirstFlush,
      'householdSize': householdSize,
      'dailyLitersPerPerson': dailyLitersPerPerson,
      'harvestableLiters': harvestableLiters,
      'recommendedTankLiters': recommendedTankLiters,
      'firstFlushLiters': firstFlushLiters,
      'estimatedSupplyDays': estimatedSupplyDays,
      'notes': notes,
      'reminders': reminders.map((item) => item.toJson()).toList(),
      'completedMilestoneIds': completedMilestoneIds,
      'isFavorite': isFavorite,
    };
  }

  factory HarvestCalculation.fromJson(Map<String, dynamic> json) {
    final periodName = json['rainfallPeriod'];
    final roofName = json['roofType'];
    final rawReminders = json['reminders'];
    final rawMilestones = json['completedMilestoneIds'];

    return HarvestCalculation(
      id: (json['id'] as String?) ?? '',
      label: (json['label'] as String?) ?? 'Roof estimate',
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      roofAreaSqMeters: (json['roofAreaSqMeters'] as num?)?.toDouble() ?? 0,
      rainfallMm: (json['rainfallMm'] as num?)?.toDouble() ?? 0,
      rainfallPeriod: RainfallPeriod.values.firstWhere(
        (period) => period.name == periodName,
        orElse: () => RainfallPeriod.monthly,
      ),
      roofType: RoofType.values.firstWhere(
        (type) => type.name == roofName,
        orElse: () => RoofType.concrete,
      ),
      applyFirstFlush: json['applyFirstFlush'] == true,
      householdSize: (json['householdSize'] as num?)?.toInt(),
      dailyLitersPerPerson:
          (json['dailyLitersPerPerson'] as num?)?.toDouble(),
      harvestableLiters: (json['harvestableLiters'] as num?)?.toDouble() ?? 0,
      recommendedTankLiters:
          (json['recommendedTankLiters'] as num?)?.toInt() ?? 500,
      firstFlushLiters: (json['firstFlushLiters'] as num?)?.toDouble() ?? 0,
      estimatedSupplyDays:
          (json['estimatedSupplyDays'] as num?)?.toDouble(),
      notes: (json['notes'] as String?) ?? '',
      reminders: rawReminders is List<dynamic>
          ? rawReminders
              .whereType<Map<String, dynamic>>()
              .map(EstimateReminder.fromJson)
              .toList()
          : const <EstimateReminder>[],
      completedMilestoneIds: rawMilestones is List<dynamic>
          ? rawMilestones.whereType<String>().toList()
          : const <String>[],
      isFavorite: json['isFavorite'] == true,
    );
  }
}
