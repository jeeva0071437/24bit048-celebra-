/// Pure metric <-> imperial conversion helpers.
abstract final class UnitConverter {
  static const double _sqFeetPerSqMeter = 10.7639104167;
  static const double _mmPerInch = 25.4;
  static const double _litersPerUsGallon = 3.785411784;

  static double sqMetersToSqFeet(double value) => value * _sqFeetPerSqMeter;

  static double sqFeetToSqMeters(double value) => value / _sqFeetPerSqMeter;

  static double mmToInches(double value) => value / _mmPerInch;

  static double inchesToMm(double value) => value * _mmPerInch;

  static double litersToGallons(double value) => value / _litersPerUsGallon;

  static double gallonsToLiters(double value) => value * _litersPerUsGallon;
}
