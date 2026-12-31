import '../models/harvest_calculation.dart';
import 'unit_converter.dart';

/// Display formatting helpers for volumes, areas, and rainfall depths.
abstract final class AppFormatters {
  static String formatVolume(double liters, UnitSystem unitSystem) {
    if (unitSystem == UnitSystem.imperial) {
      return '${UnitConverter.litersToGallons(liters).toStringAsFixed(0)} gal';
    }
    return '${liters.toStringAsFixed(0)} L';
  }

  static String formatArea(double sqMeters, UnitSystem unitSystem) {
    if (unitSystem == UnitSystem.imperial) {
      return '${UnitConverter.sqMetersToSqFeet(sqMeters).toStringAsFixed(1)} ft²';
    }
    return '${sqMeters.toStringAsFixed(1)} m²';
  }

  static String formatRainfall(double mm, UnitSystem unitSystem) {
    if (unitSystem == UnitSystem.imperial) {
      return '${UnitConverter.mmToInches(mm).toStringAsFixed(2)} in';
    }
    return '${mm.toStringAsFixed(1)} mm';
  }
}
