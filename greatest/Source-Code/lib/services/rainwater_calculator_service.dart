import '../core/app_constants.dart';
import '../models/harvest_calculation.dart';

/// Pure Dart rainwater collection and tank sizing calculations.
abstract final class RainwaterCalculatorService {
  static double estimateHarvestableLiters({
    required double roofAreaSqMeters,
    required double rainfallMm,
    required RoofType roofType,
    bool applyFirstFlush = false,
  }) {
    final effectiveRainfallMm = applyFirstFlush
        ? (rainfallMm - AppConstants.defaultFirstFlushMmPerEvent)
            .clamp(0.0, double.infinity)
        : rainfallMm;
    return roofAreaSqMeters * effectiveRainfallMm * roofType.runoffCoefficient;
  }

  static int recommendTankLiters(double harvestableLiters) {
    for (final tier in AppConstants.standardTankTiersLiters) {
      if (harvestableLiters <= tier) {
        return tier;
      }
    }
    return AppConstants.standardTankTiersLiters.last;
  }
}
