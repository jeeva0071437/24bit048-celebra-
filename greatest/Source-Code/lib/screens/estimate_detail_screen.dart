import 'package:material_ui/material_ui.dart';

import '../models/harvest_calculation.dart';
import '../providers/calculations_controller.dart';
import '../providers/scheduled_events_controller.dart';
import '../utils/formatters.dart';
import '../widgets/kpi_stat_card.dart';
import 'calculator_screen.dart';
import 'events_screen.dart';

class _MilestoneSpec {
  const _MilestoneSpec({
    required this.id,
    required this.title,
    required this.subtitle,
  });

  final String id;
  final String title;
  final String subtitle;
}

class _IdeaSpec {
  const _IdeaSpec({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

/// Full detail page for a saved estimate with notes, reminders, ideas, and milestones.
class EstimateDetailScreen extends StatefulWidget {
  const EstimateDetailScreen({
    super.key,
    required this.calculationId,
    required this.calculationsController,
    this.eventsController,
    this.unitSystem = UnitSystem.metric,
    this.onDelete,
  });

  final String calculationId;
  final CalculationsController calculationsController;
  final ScheduledEventsController? eventsController;
  final UnitSystem unitSystem;
  final VoidCallback? onDelete;

  static const List<_MilestoneSpec> _milestones = <_MilestoneSpec>[
    _MilestoneSpec(
      id: 'measured',
      title: 'Catchment measured',
      subtitle: 'Confirmed roof area and gutter slope',
    ),
    _MilestoneSpec(
      id: 'first_flush_planned',
      title: 'First-flush planned',
      subtitle: 'Sized diverter and leaf-guard screen',
    ),
    _MilestoneSpec(
      id: 'tank_selected',
      title: 'Storage tank selected',
      subtitle: 'Chosen tank tier and base footprint',
    ),
    _MilestoneSpec(
      id: 'installed',
      title: 'System installed & tested',
      subtitle: 'Verified inflow, overflow, and outlet seals',
    ),
  ];

  @override
  State<EstimateDetailScreen> createState() => _EstimateDetailScreenState();
}

class _EstimateDetailScreenState extends State<EstimateDetailScreen> {
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _reminderController = TextEditingController();
  bool _notesInitialized = false;

  @override
  void dispose() {
    _notesController.dispose();
    _reminderController.dispose();
    super.dispose();
  }

  List<_IdeaSpec> _buildIdeas(HarvestCalculation calc) {
    final ideas = <_IdeaSpec>[];

    if (!calc.applyFirstFlush) {
      ideas.add(
        const _IdeaSpec(
          icon: Icons.filter_alt_outlined,
          title: 'Add a first-flush diverter',
          description:
              'Diverting the initial 2 mm of rainfall keeps dust and bird debris out of stored water.',
        ),
      );
    }

    if (calc.roofType.runoffCoefficient < 0.85) {
      ideas.add(
        _IdeaSpec(
          icon: Icons.cleaning_services_outlined,
          title: 'Boost catchment efficiency',
          description:
              'Periodic brushing and smooth gutter lining reduce absorption loss on porous roof surfaces.',
        ),
      );
    }

    if (calc.recommendedTankLiters >= 5000) {
      ideas.add(
        const _IdeaSpec(
          icon: Icons.hub_outlined,
          title: 'Consider a modular twin-tank setup',
          description:
              'Splitting large storage into linked tanks simplifies sediment cleaning and placement.',
        ),
      );
    } else {
      ideas.add(
        const _IdeaSpec(
          icon: Icons.grass_outlined,
          title: 'Pair overflow with a recharge pit',
          description:
              'Routing excess monsoon flow into soil helps restore local groundwater safely.',
        ),
      );
    }

    if (calc.estimatedSupplyDays == null) {
      ideas.add(
        const _IdeaSpec(
          icon: Icons.groups_outlined,
          title: 'Estimate household supply days',
          description:
              'Add household size and daily demand per person to see how long this reserve lasts.',
        ),
      );
    }

    return ideas;
  }

  Future<void> _saveNotes() async {
    await widget.calculationsController.updateNotes(
      widget.calculationId,
      _notesController.text,
    );
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Notes saved')),
    );
  }

  Future<void> _addReminder() async {
    final text = _reminderController.text.trim();
    if (text.isEmpty) {
      return;
    }
    await widget.calculationsController.addReminder(
      widget.calculationId,
      text,
    );
    _reminderController.clear();
  }

  void _handleDelete() {
    Navigator.of(context).pop();
    if (widget.onDelete != null) {
      widget.onDelete!();
    } else {
      widget.calculationsController.removeById(widget.calculationId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final controller = widget.calculationsController;
    final eventsController = widget.eventsController;
    final listenable = eventsController == null
        ? controller
        : Listenable.merge(<Listenable>[controller, eventsController]);

    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final calc = controller.findById(widget.calculationId);
        if (calc == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Estimate details')),
            body: const Center(child: Text('Estimate no longer available')),
          );
        }

        if (!_notesInitialized) {
          _notesController.text = calc.notes;
          _notesInitialized = true;
        }

        final ideas = _buildIdeas(calc);
        final completedCount = EstimateDetailScreen._milestones
            .where((m) => calc.completedMilestoneIds.contains(m.id))
            .length;
        final totalMilestones = EstimateDetailScreen._milestones.length;
        final progress = completedCount / totalMilestones;

        return Scaffold(
          appBar: AppBar(
            title: Text(calc.label),
            actions: [
              IconButton(
                tooltip: calc.isFavorite
                    ? 'Remove favorite'
                    : 'Add to favorites',
                onPressed: () => controller.toggleFavorite(calc.id),
                icon: Icon(
                  calc.isFavorite
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: calc.isFavorite
                      ? colors.tertiary
                      : colors.onSurfaceVariant,
                ),
              ),
              IconButton(
                tooltip: 'Edit estimate',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CalculatorScreen(
                        calculationsController: controller,
                        editingCalculation: calc,
                        unitSystem: widget.unitSystem,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete estimate',
                onPressed: _handleDelete,
                icon: Icon(Icons.delete_outline, color: colors.error),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Text(
                '${calc.roofType.label} • ${calc.rainfallPeriod.label} • Runoff ${calc.roofType.runoffCoefficient.toStringAsFixed(2)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.water_drop_outlined,
                      label: 'Harvestable yield',
                      value: AppFormatters.formatVolume(
                        calc.harvestableLiters,
                        widget.unitSystem,
                      ),
                      subtitle: AppFormatters.formatRainfall(
                        calc.rainfallMm,
                        widget.unitSystem,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.storage_outlined,
                      label: 'Recommended tank',
                      value: AppFormatters.formatVolume(
                        calc.recommendedTankLiters.toDouble(),
                        widget.unitSystem,
                      ),
                      subtitle: AppFormatters.formatArea(
                        calc.roofAreaSqMeters,
                        widget.unitSystem,
                      ),
                    ),
                  ),
                ],
              ),
              if (calc.estimatedSupplyDays != null || calc.applyFirstFlush) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        if (calc.applyFirstFlush)
                          _InfoRow(
                            label: 'First-flush diversion',
                            value: AppFormatters.formatVolume(
                              calc.firstFlushLiters,
                              widget.unitSystem,
                            ),
                          ),
                        if (calc.estimatedSupplyDays != null)
                          _InfoRow(
                            label: 'Estimated supply',
                            value:
                                '${calc.estimatedSupplyDays!.toStringAsFixed(1)} days',
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Text(
                'Notes',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _notesController,
                        minLines: 2,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          hintText:
                              'Add site observations, gutter slope, or pipe routing notes...',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: _saveNotes,
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('Save note'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Reminders',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _reminderController,
                              onSubmitted: (_) => _addReminder(),
                              decoration: const InputDecoration(
                                hintText: 'Add a maintenance reminder...',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            tooltip: 'Add reminder',
                            onPressed: _addReminder,
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (calc.reminders.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            'No reminders yet.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        ...calc.reminders.map(
                          (reminder) => CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: reminder.isDone,
                            onChanged: (_) => controller.toggleReminder(
                              calc.id,
                              reminder.id,
                            ),
                            title: Text(
                              reminder.title,
                              style: reminder.isDone
                                  ? TextStyle(
                                      decoration: TextDecoration.lineThrough,
                                      color: colors.onSurfaceVariant,
                                    )
                                  : null,
                            ),
                            secondary: IconButton(
                              tooltip: 'Remove reminder',
                              onPressed: () => controller.removeReminder(
                                calc.id,
                                reminder.id,
                              ),
                              icon: const Icon(Icons.close, size: 18),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Ideas',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              ...ideas.map(
                (idea) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colors.tertiaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          idea.icon,
                          color: colors.onTertiaryContainer,
                        ),
                      ),
                      title: Text(
                        idea.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(idea.description),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Milestones',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '$completedCount / $totalMilestones completed',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(value: progress, minHeight: 6),
              ),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: EstimateDetailScreen._milestones
                      .map(
                        (milestone) => CheckboxListTile(
                          value: calc.completedMilestoneIds
                              .contains(milestone.id),
                          onChanged: (_) => controller.toggleMilestone(
                            calc.id,
                            milestone.id,
                          ),
                          title: Text(milestone.title),
                          subtitle: Text(milestone.subtitle),
                        ),
                      )
                      .toList(),
                ),
              ),
              if (eventsController != null) ...[
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Linked tasks & milestones',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        final now = DateTime.now();
                        showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => EventEditorSheet(
                            initialDate: DateTime(now.year, now.month, now.day),
                            initialLinkedCalculationId: calc.id,
                            availableCalculations: controller.calculations,
                            onSave: eventsController.add,
                          ),
                        );
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add dated task'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Card(
                  child: Builder(
                    builder: (context) {
                      final linked =
                          eventsController.eventsForCalculation(calc.id);
                      if (linked.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'No dated tasks or milestones linked to this estimate yet.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        );
                      }
                      return Column(
                        children: linked
                            .map(
                              (event) => CheckboxListTile(
                                value: event.isDone,
                                onChanged: (_) =>
                                    eventsController.toggleDone(event.id),
                                title: Text(event.title),
                                subtitle: Text(
                                  '${event.kind.label} • ${event.priority.label} priority • ${event.countdownLabel(DateTime.now())}',
                                ),
                              ),
                            )
                            .toList(),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _handleDelete,
                icon: Icon(Icons.delete_outline, color: colors.error),
                label: Text(
                  'Delete estimate',
                  style: TextStyle(color: colors.error),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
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
