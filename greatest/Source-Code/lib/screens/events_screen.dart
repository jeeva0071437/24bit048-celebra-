import 'package:material_ui/material_ui.dart';

import '../models/harvest_calculation.dart';
import '../models/scheduled_event.dart';
import '../providers/calculations_controller.dart';
import '../providers/scheduled_events_controller.dart';
import '../utils/validators.dart';
import '../widgets/empty_state_view.dart';
import 'estimate_detail_screen.dart';

/// Dated task and milestone management screen with priority and estimate links.
class EventsScreen extends StatelessWidget {
  const EventsScreen({
    super.key,
    required this.eventsController,
    this.calculationsController,
    this.unitSystem = UnitSystem.metric,
    this.referenceDate,
  });

  final ScheduledEventsController eventsController;
  final CalculationsController? calculationsController;
  final UnitSystem unitSystem;
  final DateTime? referenceDate;

  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _formatDate(DateTime date) =>
      '${_months[date.month - 1]} ${date.day}, ${date.year}';

  Future<void> _openEditor(
    BuildContext context, {
    ScheduledEvent? editing,
  }) async {
    final now = referenceDate ?? DateTime.now();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => EventEditorSheet(
        editing: editing,
        initialDate: editing?.dueDate ?? DateTime(now.year, now.month, now.day),
        availableCalculations:
            calculationsController?.calculations ?? const <HarvestCalculation>[],
        onSave: (event) async {
          if (editing == null) {
            await eventsController.add(event);
          } else {
            await eventsController.update(event);
          }
        },
      ),
    );
  }

  Future<void> _undoLast(BuildContext context) async {
    final undone = await eventsController.undoLastChange();
    if (!undone || !context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Reverted last change')),
      );
  }

  Future<void> _changeStatusWithUndo(
    BuildContext context,
    ScheduledEvent event,
    EventStatus nextStatus,
  ) async {
    final previous = await eventsController.updateStatus(event.id, nextStatus);
    if (previous == null || !context.mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('"${event.title}" → ${nextStatus.label}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => eventsController.restore(previous),
        ),
      ),
    );
  }

  Future<void> _deleteWithUndo(
    BuildContext context,
    ScheduledEvent event,
  ) async {
    final removed = await eventsController.removeById(event.id);
    if (removed == null || !context.mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Removed "${removed.title}"'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => eventsController.restore(removed),
        ),
      ),
    );
  }

  void _openHelpersSheet(BuildContext context, ScheduledEvent event) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => HelperRosterSheet(
        eventId: event.id,
        eventsController: eventsController,
      ),
    );
  }

  void _openLinkedEstimate(BuildContext context, String calcId) {
    final calcController = calculationsController;
    if (calcController == null) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EstimateDetailScreen(
          calculationId: calcId,
          calculationsController: calcController,
          eventsController: eventsController,
          unitSystem: unitSystem,
          onDelete: () => calcController.removeById(calcId),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final now = referenceDate ?? DateTime.now();
    final listenable = calculationsController == null
        ? eventsController
        : Listenable.merge(
            <Listenable>[eventsController, calculationsController!],
          );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks & events'),
        actions: [
          ListenableBuilder(
            listenable: eventsController,
            builder: (context, _) {
              if (!eventsController.canUndo) {
                return const SizedBox.shrink();
              }
              return IconButton(
                tooltip: 'Undo last change',
                onPressed: () => _undoLast(context),
                icon: const Icon(Icons.undo),
              );
            },
          ),
          if (eventsController.isEmpty)
            IconButton(
              tooltip: 'Load sample schedule',
              onPressed: () => eventsController.loadSampleEvents(now: now),
              icon: const Icon(Icons.dataset_outlined),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('New event'),
      ),
      body: ListenableBuilder(
        listenable: listenable,
        builder: (context, _) {
          final items = eventsController.filteredEvents(now: now);
          final filter = eventsController.filter;
          final overdueTotal = eventsController.overdueCount(now: now);
          final dueSoonTotal = eventsController.dueSoonCount(now: now);
          final alertTotal = overdueTotal + dueSoonTotal;
          final totalEvents = eventsController.events.length;
          final progress = eventsController.completionProgress;
          final progressPercent = (progress * 100).round();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: _SummaryPill(
                        label: 'Upcoming',
                        value: '${eventsController.upcomingCount(now: now)}',
                        color: colors.primaryContainer,
                        onColor: colors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SummaryPill(
                        label: 'Overdue',
                        value: '$overdueTotal',
                        color: colors.errorContainer,
                        onColor: colors.onErrorContainer,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SummaryPill(
                        label: 'Done',
                        value: '${eventsController.completedCount}',
                        color: colors.secondaryContainer,
                        onColor: colors.onSecondaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              if (totalEvents > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Progress: ${eventsController.completedCount} / $totalEvents ($progressPercent%)',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                '${eventsController.statusCount(EventStatus.inProgress)} active',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (alertTotal > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Material(
                    color: overdueTotal > 0
                        ? colors.errorContainer
                        : colors.tertiaryContainer,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => eventsController.setFilter(
                        overdueTotal > 0
                            ? EventFilter.overdue
                            : EventFilter.dueSoon,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.notifications_active_outlined,
                              size: 18,
                              color: overdueTotal > 0
                                  ? colors.onErrorContainer
                                  : colors.onTertiaryContainer,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '$alertTotal due-date ${alertTotal == 1 ? 'alert' : 'alerts'}: $overdueTotal overdue, $dueSoonTotal due soon',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: overdueTotal > 0
                                      ? colors.onErrorContainer
                                      : colors.onTertiaryContainer,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              size: 18,
                              color: overdueTotal > 0
                                  ? colors.onErrorContainer
                                  : colors.onTertiaryContainer,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: EventFilter.values
                      .map(
                        (option) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(option.label),
                            selected: filter == option,
                            onSelected: (_) =>
                                eventsController.setFilter(option),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 8),
              const Divider(height: 1),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              EmptyStateView(
                                icon: Icons.event_available_outlined,
                                message: eventsController.isEmpty
                                    ? 'No scheduled tasks or events yet.'
                                    : 'No ${filter.label.toLowerCase()} events.',
                              ),
                              const SizedBox(height: 14),
                              if (eventsController.isEmpty)
                                OutlinedButton.icon(
                                  onPressed: () => eventsController
                                      .loadSampleEvents(now: now),
                                  icon: const Icon(Icons.dataset_outlined),
                                  label: const Text('Load sample schedule'),
                                )
                              else
                                OutlinedButton(
                                  onPressed: () => eventsController
                                      .setFilter(EventFilter.all),
                                  child: const Text('Show all events'),
                                ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final event = items[index];
                          final overdue = event.isOverdue(now);
                          final linkedCalc = event.linkedCalculationId == null
                              ? null
                              : calculationsController
                                  ?.findById(event.linkedCalculationId!);

                          final (priorityBg, priorityFg) =
                              switch (event.priority) {
                            EventPriority.high => (
                                colors.errorContainer,
                                colors.onErrorContainer,
                              ),
                            EventPriority.medium => (
                                colors.tertiaryContainer,
                                colors.onTertiaryContainer,
                              ),
                            EventPriority.low => (
                                colors.surfaceContainerHighest,
                                colors.onSurfaceVariant,
                              ),
                          };

                          return Card(
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(8, 8, 4, 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: Checkbox(
                                      value: event.isDone,
                                      onChanged: (_) => _changeStatusWithUndo(
                                        context,
                                        event,
                                        event.isDone
                                            ? EventStatus.todo
                                            : EventStatus.completed,
                                      ),
                                    ),
                                    title: Row(
                                      children: [
                                        Icon(
                                          event.kind.icon,
                                          size: 16,
                                          color: colors.primary,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            event.title,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              decoration: event.isDone
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                              color: event.isDone
                                                  ? colors.onSurfaceVariant
                                                  : colors.onSurface,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 2),
                                        Text(
                                          '${event.kind.label} • ${event.category.label} • ${_formatDate(event.dueDate)}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                        if (event.notes.isNotEmpty)
                                          Text(
                                            event.notes,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                      ],
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: overdue
                                                ? colors.errorContainer
                                                : event.isDone
                                                    ? colors
                                                        .surfaceContainerHighest
                                                    : colors.secondaryContainer,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            event.countdownLabel(now),
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: overdue
                                                  ? colors.onErrorContainer
                                                  : event.isDone
                                                      ? colors.onSurfaceVariant
                                                      : colors
                                                          .onSecondaryContainer,
                                            ),
                                          ),
                                        ),
                                        PopupMenuButton<String>(
                                          tooltip: 'Event options',
                                          onSelected: (value) {
                                            if (value == 'edit') {
                                              _openEditor(
                                                context,
                                                editing: event,
                                              );
                                            } else if (value == 'delete') {
                                              _deleteWithUndo(context, event);
                                            }
                                          },
                                          itemBuilder: (_) =>
                                              <PopupMenuEntry<String>>[
                                            const PopupMenuItem<String>(
                                              value: 'edit',
                                              child: Text('Edit event'),
                                            ),
                                            PopupMenuItem<String>(
                                              value: 'delete',
                                              child: Text(
                                                'Delete event',
                                                style: TextStyle(
                                                  color: colors.error,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 48,
                                      right: 12,
                                    ),
                                    child: Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        PopupMenuButton<EventStatus>(
                                          tooltip: 'Change status for ${event.title}',
                                          initialValue: event.status,
                                          onSelected: (status) =>
                                              _changeStatusWithUndo(
                                            context,
                                            event,
                                            status,
                                          ),
                                          itemBuilder: (_) => EventStatus.values
                                              .map(
                                                (status) =>
                                                    PopupMenuItem<EventStatus>(
                                                  value: status,
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        status.icon,
                                                        size: 18,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Text(status.label),
                                                    ],
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                          child: Chip(
                                            avatar: Icon(
                                              event.status.icon,
                                              size: 15,
                                            ),
                                            label: Text(event.status.label),
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: priorityBg,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            '${event.priority.label} priority',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: priorityFg,
                                            ),
                                          ),
                                        ),
                                        if (linkedCalc != null)
                                          ActionChip(
                                            avatar: const Icon(
                                              Icons.link,
                                              size: 16,
                                            ),
                                            label: Text(linkedCalc.label),
                                            visualDensity:
                                                VisualDensity.compact,
                                            onPressed: () =>
                                                _openLinkedEstimate(
                                              context,
                                              linkedCalc.id,
                                            ),
                                          ),
                                        ActionChip(
                                          avatar: const Icon(
                                            Icons.group_outlined,
                                            size: 16,
                                          ),
                                          label: Text(
                                            event.helpers.isEmpty
                                                ? 'Assign helpers'
                                                : '${event.confirmedHelperCount}/${event.helpers.length} confirmed',
                                          ),
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () =>
                                              _openHelpersSheet(context, event),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.value,
    required this.color,
    required this.onColor,
  });

  final String label;
  final String value;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              color: onColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(color: onColor),
          ),
        ],
      ),
    );
  }
}

/// Modal sheet for managing helper assignment, family roles, and RSVP status.
class HelperRosterSheet extends StatefulWidget {
  const HelperRosterSheet({
    super.key,
    required this.eventId,
    required this.eventsController,
  });

  final String eventId;
  final ScheduledEventsController eventsController;

  @override
  State<HelperRosterSheet> createState() => _HelperRosterSheetState();
}

class _HelperRosterSheetState extends State<HelperRosterSheet> {
  final TextEditingController _nameController = TextEditingController();
  HelperRole _selectedRole = HelperRole.coordinator;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _assignHelper() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      return;
    }
    await widget.eventsController.addHelper(
      widget.eventId,
      name: name,
      role: _selectedRole,
    );
    _nameController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return ListenableBuilder(
      listenable: widget.eventsController,
      builder: (context, _) {
        final matches = widget.eventsController.events
            .where((event) => event.id == widget.eventId);
        if (matches.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Event no longer available'),
          );
        }
        final event = matches.first;

        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Helpers & RSVP', style: theme.textTheme.titleLarge),
                const SizedBox(height: 2),
                Text(
                  event.title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryPill(
                        label: 'Confirmed',
                        value: '${event.confirmedHelperCount}',
                        color: colors.primaryContainer,
                        onColor: colors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SummaryPill(
                        label: 'Pending',
                        value: '${event.pendingHelperCount}',
                        color: colors.secondaryContainer,
                        onColor: colors.onSecondaryContainer,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SummaryPill(
                        label: 'Declined',
                        value: '${event.declinedHelperCount}',
                        color: colors.errorContainer,
                        onColor: colors.onErrorContainer,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameController,
                  onSubmitted: (_) => _assignHelper(),
                  decoration: const InputDecoration(
                    labelText: 'Member or helper name',
                    hintText: 'e.g. Meera',
                    prefixIcon: Icon(Icons.person_add_alt_1_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<HelperRole>(
                        initialValue: _selectedRole,
                        decoration: const InputDecoration(
                          labelText: 'Role',
                        ),
                        items: HelperRole.values
                            .map(
                              (role) => DropdownMenuItem<HelperRole>(
                                value: role,
                                child: Text(role.label),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedRole = value);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: _assignHelper,
                      child: const Text('Assign'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (event.helpers.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'No helpers assigned yet.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  ...event.helpers.map(
                    (helper) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          title: Text(
                            helper.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(helper.role.label),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PopupMenuButton<RsvpStatus>(
                                tooltip: 'Update RSVP for ${helper.name}',
                                initialValue: helper.rsvp,
                                onSelected: (status) =>
                                    widget.eventsController.updateHelperRsvp(
                                  event.id,
                                  helper.id,
                                  status,
                                ),
                                itemBuilder: (_) => RsvpStatus.values
                                    .map(
                                      (status) => PopupMenuItem<RsvpStatus>(
                                        value: status,
                                        child: Text(status.label),
                                      ),
                                    )
                                    .toList(),
                                child: Chip(
                                  label: Text(helper.rsvp.label),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove ${helper.name}',
                                onPressed: () => widget.eventsController
                                    .removeHelper(event.id, helper.id),
                                icon: const Icon(Icons.close, size: 18),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Reusable modal form for creating or editing dated tasks and milestones.
class EventEditorSheet extends StatefulWidget {
  const EventEditorSheet({
    super.key,
    this.editing,
    required this.initialDate,
    this.initialLinkedCalculationId,
    this.availableCalculations = const <HarvestCalculation>[],
    required this.onSave,
  });

  final ScheduledEvent? editing;
  final DateTime initialDate;
  final String? initialLinkedCalculationId;
  final List<HarvestCalculation> availableCalculations;
  final Future<void> Function(ScheduledEvent event) onSave;

  @override
  State<EventEditorSheet> createState() => _EventEditorSheetState();
}

class _EventEditorSheetState extends State<EventEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  late EventKind _kind;
  late EventPriority _priority;
  late EventCategory _category;
  late DateTime _dueDate;
  String? _linkedCalculationId;

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.editing?.title ?? '';
    _notesController.text = widget.editing?.notes ?? '';
    _kind = widget.editing?.kind ?? EventKind.task;
    _priority = widget.editing?.priority ?? EventPriority.medium;
    _category = widget.editing?.category ?? EventCategory.inspection;
    _dueDate = widget.initialDate;
    final candidateId = widget.editing?.linkedCalculationId ??
        widget.initialLinkedCalculationId;
    final exists = widget.availableCalculations
        .any((calc) => calc.id == candidateId);
    _linkedCalculationId = exists ? candidateId : null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final existing = widget.editing;
    final event = existing != null
        ? existing.copyWith(
            title: _titleController.text.trim(),
            kind: _kind,
            priority: _priority,
            category: _category,
            dueDate: _dueDate,
            linkedCalculationId: _linkedCalculationId,
            clearLinkedCalculation: _linkedCalculationId == null,
            notes: _notesController.text.trim(),
          )
        : ScheduledEvent(
            id: 'evt_${DateTime.now().microsecondsSinceEpoch}',
            title: _titleController.text.trim(),
            kind: _kind,
            priority: _priority,
            category: _category,
            dueDate: _dueDate,
            linkedCalculationId: _linkedCalculationId,
            notes: _notesController.text.trim(),
          );
    await widget.onSave(event);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.editing == null ? 'New task or milestone' : 'Edit event',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              SegmentedButton<EventKind>(
                segments: const [
                  ButtonSegment<EventKind>(
                    value: EventKind.task,
                    icon: Icon(Icons.task_alt_outlined),
                    label: Text('Task'),
                  ),
                  ButtonSegment<EventKind>(
                    value: EventKind.milestone,
                    icon: Icon(Icons.flag_outlined),
                    label: Text('Milestone'),
                  ),
                ],
                selected: <EventKind>{_kind},
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    setState(() => _kind = selection.first);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'e.g. Clean gutter screens',
                ),
                validator: (value) => AppValidators.requiredText(
                  value,
                  fieldName: 'a title',
                ),
              ),
              const SizedBox(height: 12),
              Text('Priority', style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              SegmentedButton<EventPriority>(
                segments: const [
                  ButtonSegment<EventPriority>(
                    value: EventPriority.low,
                    label: Text('Low'),
                  ),
                  ButtonSegment<EventPriority>(
                    value: EventPriority.medium,
                    label: Text('Medium'),
                  ),
                  ButtonSegment<EventPriority>(
                    value: EventPriority.high,
                    label: Text('High'),
                  ),
                ],
                selected: <EventPriority>{_priority},
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    setState(() => _priority = selection.first);
                  }
                },
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: EventCategory.values
                    .map(
                      (category) => ChoiceChip(
                        label: Text(category.label),
                        selected: _category == category,
                        onSelected: (_) =>
                            setState(() => _category = category),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  'Due date: ${_dueDate.year}-${_dueDate.month.toString().padLeft(2, '0')}-${_dueDate.day.toString().padLeft(2, '0')}',
                ),
              ),
              if (widget.availableCalculations.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: _linkedCalculationId,
                  decoration: const InputDecoration(
                    labelText: 'Linked estimate (optional)',
                    prefixIcon: Icon(Icons.link),
                  ),
                  items: <DropdownMenuItem<String?>>[
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('None'),
                    ),
                    ...widget.availableCalculations.map(
                      (calc) => DropdownMenuItem<String?>(
                        value: calc.id,
                        child: Text(calc.label),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _linkedCalculationId = value),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                minLines: 2,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _submit,
                      child: Text(
                        widget.editing == null ? 'Add event' : 'Save changes',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
