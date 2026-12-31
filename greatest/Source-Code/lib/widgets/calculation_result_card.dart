import 'package:material_ui/material_ui.dart';

import '../models/harvest_calculation.dart';
import '../utils/formatters.dart';

/// Displays live rainwater calculation output and recommended storage tank tier.
class CalculationResultCard extends StatelessWidget {
  const CalculationResultCard({
    super.key,
    required this.harvestableLiters,
    required this.recommendedTankLiters,
    required this.firstFlushLiters,
    required this.runoffCoefficient,
    required this.unitSystem,
    this.estimatedSupplyDays,
  });

  final double harvestableLiters;
  final int recommendedTankLiters;
  final double firstFlushLiters;
  final double runoffCoefficient;
  final UnitSystem unitSystem;
  final double? estimatedSupplyDays;

  String get _efficiencyLabel {
    if (runoffCoefficient >= 0.85) {
      return 'High efficiency';
    }
    if (runoffCoefficient >= 0.75) {
      return 'Moderate efficiency';
    }
    return 'Standard efficiency';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      color: colors.primaryContainer.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.water_drop_rounded, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Estimated potential',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _efficiencyLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSecondaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              AppFormatters.formatVolume(harvestableLiters, unitSystem),
              style: theme.textTheme.headlineMedium?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Recommended tank: ${AppFormatters.formatVolume(recommendedTankLiters.toDouble(), unitSystem)}',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _ResultMeta(
                    label: 'Runoff factor',
                    value: runoffCoefficient.toStringAsFixed(2),
                  ),
                ),
                Expanded(
                  child: _ResultMeta(
                    label: 'First-flush',
                    value: firstFlushLiters > 0
                        ? AppFormatters.formatVolume(
                            firstFlushLiters,
                            unitSystem,
                          )
                        : 'Off',
                  ),
                ),
                if (estimatedSupplyDays != null)
                  Expanded(
                    child: _ResultMeta(
                      label: 'Supply',
                      value: '${estimatedSupplyDays!.toStringAsFixed(1)} d',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultMeta extends StatelessWidget {
  const _ResultMeta({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
