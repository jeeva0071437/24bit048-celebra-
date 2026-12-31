import 'package:flutter/foundation.dart';

import '../models/harvest_calculation.dart';

/// Starter state controller for saved rainwater calculations.
class CalculationsController extends ChangeNotifier {
  final List<HarvestCalculation> _calculations = <HarvestCalculation>[];

  List<HarvestCalculation> get calculations =>
      List<HarvestCalculation>.unmodifiable(_calculations);

  bool get isEmpty => _calculations.isEmpty;
}
