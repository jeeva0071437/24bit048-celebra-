import 'package:material_ui/material_ui.dart';

import '../models/harvest_calculation.dart';
import '../utils/formatters.dart';

/// Bottom sheet displaying a saved calculation breakdown and actions.
class CalculationDetailSheet extends StatelessWidget {
  const CalculationDetailSheet({
    super.key,
    required this.calculation,
    required this.unitSystem,
    this.onDelete,
  });

  final HarvestCalculation calculation;
  final UnitSystem unitSystem;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(calculation.label, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              '${calculation.roofType.label} • ${calculation.rainfallPeriod.label}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            _DetailRow(
              label: 'Harvestable yield',
              value: AppFormatters.formatVolume(
                calculation.harvestableLiters,
                unitSystem,
              ),
            ),
            _DetailRow(
              label: 'Recommended tank',
              value: AppFormatters.formatVolume(
                calculation.recommendedTankLiters.toDouble(),
                unitSystem,
              ),
            ),
            _DetailRow(
              label: 'Roof area',
              value: AppFormatters.formatArea(
                calculation.roofAreaSqMeters,
                unitSystem,
              ),
            ),
            _DetailRow(
              label: 'Rainfall',
              value: AppFormatters.formatRainfall(
                calculation.rainfallMm,
                unitSystem,
              ),
            ),
            _DetailRow(
              label: 'Runoff coefficient',
              value: calculation.roofType.runoffCoefficient.toStringAsFixed(2),
            ),
            if (calculation.applyFirstFlush)
              _DetailRow(
                label: 'First-flush diversion',
                value: AppFormatters.formatVolume(
                  calculation.firstFlushLiters,
                  unitSystem,
                ),
              ),
            if (calculation.estimatedSupplyDays != null)
              _DetailRow(
                label: 'Estimated supply',
                value:
                    '${calculation.estimatedSupplyDays!.toStringAsFixed(1)} days',
              ),
            if (onDelete != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onDelete!();
                  },
                  icon: Icon(Icons.delete_outline, color: colors.error),
                  label: Text(
                    'Delete estimate',
                    style: TextStyle(color: colors.error),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
