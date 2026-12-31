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
}
