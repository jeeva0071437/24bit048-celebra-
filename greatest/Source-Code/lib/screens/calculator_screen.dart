import 'package:material_ui/material_ui.dart';

import '../core/app_constants.dart';
import '../models/harvest_calculation.dart';
import '../providers/calculations_controller.dart';
import '../services/rainwater_calculator_service.dart';
import '../utils/unit_converter.dart';
import '../utils/validators.dart';
import '../widgets/calculation_result_card.dart';
import '../widgets/theme_mode_sheet.dart';
import 'estimate_detail_screen.dart';

class _PreviewOutput {
  const _PreviewOutput({
    required this.roofAreaSqMeters,
    required this.rainfallMm,
    required this.harvestableLiters,
    required this.recommendedTankLiters,
    required this.firstFlushLiters,
    this.householdSize,
    this.dailyLitersPerPerson,
    this.estimatedSupplyDays,
  });

  final double roofAreaSqMeters;
  final double rainfallMm;
  final double harvestableLiters;
  final int recommendedTankLiters;
  final double firstFlushLiters;
  final int? householdSize;
  final double? dailyLitersPerPerson;
  final double? estimatedSupplyDays;
}

/// Validated rainwater calculation form with create/edit modes and local storage.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({
    super.key,
    required this.calculationsController,
    this.editingCalculation,
    this.unitSystem = UnitSystem.metric,
    this.onUnitSystemChanged,
    this.themeMode = ThemeMode.system,
    this.onOpenThemeSettings,
  });

  final CalculationsController calculationsController;
  final HarvestCalculation? editingCalculation;
  final UnitSystem unitSystem;
  final ValueChanged<UnitSystem>? onUnitSystemChanged;
  final ThemeMode themeMode;
  final VoidCallback? onOpenThemeSettings;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _labelController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();
  final TextEditingController _rainfallController = TextEditingController();
  final TextEditingController _householdController = TextEditingController();
  final TextEditingController _dailyUsageController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  late UnitSystem _unitSystem;
  RainfallPeriod _rainfallPeriod = RainfallPeriod.monthly;
  RoofType _roofType = RoofType.metal;
  bool _applyFirstFlush = true;
  bool _submittedOnce = false;

  bool get _isEditing => widget.editingCalculation != null;

  @override
  void initState() {
    super.initState();
    _unitSystem = widget.unitSystem;
    final existing = widget.editingCalculation;
    if (existing != null) {
      final isImperial = _unitSystem == UnitSystem.imperial;
      _labelController.text = existing.label;
      _areaController.text = (isImperial
              ? UnitConverter.sqMetersToSqFeet(existing.roofAreaSqMeters)
              : existing.roofAreaSqMeters)
          .toStringAsFixed(isImperial ? 1 : 0);
      _rainfallController.text = (isImperial
              ? UnitConverter.mmToInches(existing.rainfallMm)
              : existing.rainfallMm)
          .toStringAsFixed(isImperial ? 2 : 1);
      if (existing.householdSize != null) {
        _householdController.text = '${existing.householdSize}';
      }
      if (existing.dailyLitersPerPerson != null) {
        _dailyUsageController.text = (isImperial
                ? UnitConverter.litersToGallons(existing.dailyLitersPerPerson!)
                : existing.dailyLitersPerPerson!)
            .toStringAsFixed(0);
      }
      _notesController.text = existing.notes;
      _rainfallPeriod = existing.rainfallPeriod;
      _roofType = existing.roofType;
      _applyFirstFlush = existing.applyFirstFlush;
    }
  }

  @override
  void didUpdateWidget(covariant CalculatorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.unitSystem != widget.unitSystem &&
        widget.unitSystem != _unitSystem) {
      _unitSystem = widget.unitSystem;
    }
  }

  @override
  void dispose() {
    _labelController.dispose();
    _areaController.dispose();
    _rainfallController.dispose();
    _householdController.dispose();
    _dailyUsageController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _setUnitSystem(UnitSystem next) {
    if (_unitSystem == next) {
      return;
    }
    setState(() => _unitSystem = next);
    widget.onUnitSystemChanged?.call(next);
  }

  _PreviewOutput? _computePreview() {
    final areaRaw = double.tryParse(_areaController.text.trim());
    final rainfallRaw = double.tryParse(_rainfallController.text.trim());
    if (areaRaw == null ||
        areaRaw <= 0 ||
        rainfallRaw == null ||
        rainfallRaw <= 0) {
      return null;
    }

    final roofAreaSqMeters = _unitSystem == UnitSystem.imperial
        ? UnitConverter.sqFeetToSqMeters(areaRaw)
        : areaRaw;
    final rainfallMm = _unitSystem == UnitSystem.imperial
        ? UnitConverter.inchesToMm(rainfallRaw)
        : rainfallRaw;

    final harvestableLiters =
        RainwaterCalculatorService.estimateHarvestableLiters(
      roofAreaSqMeters: roofAreaSqMeters,
      rainfallMm: rainfallMm,
      roofType: _roofType,
      applyFirstFlush: _applyFirstFlush,
    );
    final firstFlushLiters = _applyFirstFlush
        ? roofAreaSqMeters * AppConstants.defaultFirstFlushMmPerEvent
        : 0.0;
    final recommendedTankLiters =
        RainwaterCalculatorService.recommendTankLiters(harvestableLiters);

    final householdSize = int.tryParse(_householdController.text.trim());
    final dailyRaw = double.tryParse(_dailyUsageController.text.trim());
    final dailyLiters = dailyRaw == null || dailyRaw <= 0
        ? null
        : (_unitSystem == UnitSystem.imperial
            ? UnitConverter.gallonsToLiters(dailyRaw)
            : dailyRaw);

    final supplyDays = (householdSize != null &&
            householdSize > 0 &&
            dailyLiters != null &&
            dailyLiters > 0)
        ? harvestableLiters / (householdSize * dailyLiters)
        : null;

    return _PreviewOutput(
      roofAreaSqMeters: roofAreaSqMeters,
      rainfallMm: rainfallMm,
      harvestableLiters: harvestableLiters,
      recommendedTankLiters: recommendedTankLiters,
      firstFlushLiters: firstFlushLiters,
      householdSize:
          householdSize != null && householdSize > 0 ? householdSize : null,
      dailyLitersPerPerson: dailyLiters,
      estimatedSupplyDays: supplyDays,
    );
  }

  Future<void> _saveEstimate() async {
    setState(() => _submittedOnce = true);
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final preview = _computePreview();
    if (preview == null) {
      return;
    }

    final existing = widget.editingCalculation;
    if (existing != null) {
      final updated = existing.copyWith(
        label: _labelController.text.trim(),
        roofAreaSqMeters: preview.roofAreaSqMeters,
        rainfallMm: preview.rainfallMm,
        rainfallPeriod: _rainfallPeriod,
        roofType: _roofType,
        applyFirstFlush: _applyFirstFlush,
        householdSize: preview.householdSize,
        dailyLitersPerPerson: preview.dailyLitersPerPerson,
        harvestableLiters: preview.harvestableLiters,
        recommendedTankLiters: preview.recommendedTankLiters,
        firstFlushLiters: preview.firstFlushLiters,
        estimatedSupplyDays: preview.estimatedSupplyDays,
        notes: _notesController.text.trim(),
      );
      await widget.calculationsController.updateCalculation(updated);
      if (!mounted) {
        return;
      }
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text('Updated "${updated.label}"')),
      );
      return;
    }

    final calc = HarvestCalculation(
      id: 'calc_${DateTime.now().microsecondsSinceEpoch}',
      label: _labelController.text.trim(),
      createdAt: DateTime.now(),
      roofAreaSqMeters: preview.roofAreaSqMeters,
      rainfallMm: preview.rainfallMm,
      rainfallPeriod: _rainfallPeriod,
      roofType: _roofType,
      applyFirstFlush: _applyFirstFlush,
      householdSize: preview.householdSize,
      dailyLitersPerPerson: preview.dailyLitersPerPerson,
      harvestableLiters: preview.harvestableLiters,
      recommendedTankLiters: preview.recommendedTankLiters,
      firstFlushLiters: preview.firstFlushLiters,
      estimatedSupplyDays: preview.estimatedSupplyDays,
      notes: _notesController.text.trim(),
    );

    await widget.calculationsController.add(calc);
    if (!mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Saved "${calc.label}"'),
        action: SnackBarAction(
          label: 'View',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => EstimateDetailScreen(
                  calculationId: calc.id,
                  calculationsController: widget.calculationsController,
                  unitSystem: _unitSystem,
                  onDelete: () =>
                      widget.calculationsController.removeById(calc.id),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _labelController.clear();
    _areaController.clear();
    _rainfallController.clear();
    _householdController.clear();
    _dailyUsageController.clear();
    _notesController.clear();
    setState(() {
      _submittedOnce = false;
      _rainfallPeriod = RainfallPeriod.monthly;
      _roofType = RoofType.metal;
      _applyFirstFlush = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isImperial = _unitSystem == UnitSystem.imperial;
    final maxArea = isImperial
        ? UnitConverter.sqMetersToSqFeet(
            AppConstants.maxReasonableRoofAreaSqMeters,
          )
        : AppConstants.maxReasonableRoofAreaSqMeters;
    final maxRainfall = isImperial
        ? UnitConverter.mmToInches(AppConstants.maxReasonableRainfallMm)
        : AppConstants.maxReasonableRainfallMm;
    final preview = _computePreview();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit estimate' : 'Rainwater calculator'),
        actions: [
          if (widget.onOpenThemeSettings != null)
            IconButton(
              tooltip:
                  'Theme: ${ThemeModeSheet.labelForThemeMode(widget.themeMode)}',
              onPressed: widget.onOpenThemeSettings,
              icon: Icon(ThemeModeSheet.iconForThemeMode(widget.themeMode)),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: _submittedOnce
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: ListView(
          key: _isEditing
              ? null
              : const PageStorageKey<String>('calculator_form'),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<UnitSystem>(
                segments: const [
                  ButtonSegment<UnitSystem>(
                    value: UnitSystem.metric,
                    label: Text('Metric (m², mm, L)'),
                  ),
                  ButtonSegment<UnitSystem>(
                    value: UnitSystem.imperial,
                    label: Text('Imperial (ft², in, gal)'),
                  ),
                ],
                selected: <UnitSystem>{_unitSystem},
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    _setUnitSystem(selection.first);
                  }
                },
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _labelController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Estimate name',
                hintText: 'e.g. Main house roof',
                prefixIcon: Icon(Icons.home_work_outlined),
              ),
              validator: (value) => AppValidators.requiredText(
                value,
                fieldName: 'an estimate name',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _areaController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText:
                    isImperial ? 'Roof area (ft²)' : 'Roof area (m²)',
                hintText: isImperial ? 'e.g. 1000' : 'e.g. 100',
                prefixIcon: const Icon(Icons.square_foot_outlined),
              ),
              validator: (value) => AppValidators.positiveNumber(
                value,
                fieldName: 'roof area',
                maxValue: maxArea,
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _rainfallController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText:
                    isImperial ? 'Rainfall depth (in)' : 'Rainfall depth (mm)',
                hintText: isImperial ? 'e.g. 4.5' : 'e.g. 120',
                prefixIcon: const Icon(Icons.cloudy_snowing),
              ),
              validator: (value) => AppValidators.positiveNumber(
                value,
                fieldName: 'rainfall depth',
                maxValue: maxRainfall,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Rainfall period',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<RainfallPeriod>(
                segments: const [
                  ButtonSegment<RainfallPeriod>(
                    value: RainfallPeriod.monthly,
                    label: Text('Monthly'),
                  ),
                  ButtonSegment<RainfallPeriod>(
                    value: RainfallPeriod.annual,
                    label: Text('Annual'),
                  ),
                ],
                selected: <RainfallPeriod>{_rainfallPeriod},
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    setState(() => _rainfallPeriod = selection.first);
                  }
                },
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Roof material & runoff factor',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: RoofType.values
                  .map(
                    (type) => ChoiceChip(
                      label: Text(
                        '${type.label} (${type.runoffCoefficient.toStringAsFixed(2)})',
                      ),
                      selected: _roofType == type,
                      onSelected: (_) => setState(() => _roofType = type),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            Card(
              child: SwitchListTile(
                value: _applyFirstFlush,
                onChanged: (value) =>
                    setState(() => _applyFirstFlush = value),
                title: const Text('Apply first-flush deduction'),
                subtitle: const Text(
                  'Subtracted 2 mm initial runoff for cleaner stored water',
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Household demand (optional)',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _householdController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'People',
                      hintText: 'e.g. 4',
                    ),
                    validator: (value) => AppValidators.optionalPositiveInt(
                      value,
                      fieldName: 'Household size',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _dailyUsageController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: isImperial
                          ? 'Daily use (gal)'
                          : 'Daily use (L)',
                      hintText: isImperial ? 'e.g. 36' : 'e.g. 135',
                    ),
                    validator: (value) =>
                        AppValidators.optionalPositiveNumber(
                      value,
                      fieldName: 'Daily use',
                      maxValue: 5000,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesController,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'Pipe routing, gutter slope, or tank placement',
              ),
            ),
            if (preview != null) ...[
              const SizedBox(height: 20),
              CalculationResultCard(
                harvestableLiters: preview.harvestableLiters,
                recommendedTankLiters: preview.recommendedTankLiters,
                firstFlushLiters: preview.firstFlushLiters,
                runoffCoefficient: _roofType.runoffCoefficient,
                unitSystem: _unitSystem,
                estimatedSupplyDays: preview.estimatedSupplyDays,
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                OutlinedButton(
                  onPressed: _isEditing
                      ? () => Navigator.of(context).pop()
                      : _resetForm,
                  child: Text(_isEditing ? 'Cancel' : 'Reset'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _saveEstimate,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(
                      _isEditing ? 'Update estimate' : 'Save estimate',
                    ),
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
