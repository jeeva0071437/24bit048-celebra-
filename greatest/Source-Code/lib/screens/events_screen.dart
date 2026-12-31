import 'package:material_ui/material_ui.dart';

import '../models/scheduled_event.dart';
import '../providers/scheduled_events_controller.dart';
import '../utils/validators.dart';
import '../widgets/empty_state_view.dart';

/// Dated task and seasonal event management screen with offline persistence.
class EventsScreen extends StatelessWidget {
  const EventsScreen({
    super.key,
    required this.eventsController,
    this.referenceDate,
  });

  final ScheduledEventsController eventsController;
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
      builder: (sheetContext) => _EventEditorSheet(
        editing: editing,
        initialDate: editing?.dueDate ?? DateTime(now.year, now.month, now.day),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final now = referenceDate ?? DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks & events'),
        actions: [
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
        listenable: eventsController,
        builder: (context, _) {
          final items = eventsController.filteredEvents(now: now);
          final filter = eventsController.filter;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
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
                        value: '${eventsController.overdueCount(now: now)}',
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
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.fromLTRB(
                                8,
                                6,
                                4,
                                6,
                              ),
                              leading: Checkbox(
                                value: event.isDone,
                                onChanged: (_) =>
                                    eventsController.toggleDone(event.id),
                              ),
                              title: Text(
                                event.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  decoration: event.isDone
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: event.isDone
                                      ? colors.onSurfaceVariant
                                      : colors.onSurface,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 2),
                                  Text(
                                    '${event.category.label} • ${_formatDate(event.dueDate)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                  if (event.notes.isNotEmpty)
                                    Text(
                                      event.notes,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall?.copyWith(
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
                                              ? colors.surfaceContainerHighest
                                              : colors.secondaryContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      event.countdownLabel(now),
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: overdue
                                            ? colors.onErrorContainer
                                            : event.isDone
                                                ? colors.onSurfaceVariant
                                                : colors.onSecondaryContainer,
                                      ),
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    tooltip: 'Event options',
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        _openEditor(context, editing: event);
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
                                          style: TextStyle(color: colors.error),
                                        ),
                                      ),
                                    ],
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

class _EventEditorSheet extends StatefulWidget {
  const _EventEditorSheet({
    this.editing,
    required this.initialDate,
    required this.onSave,
  });

  final ScheduledEvent? editing;
  final DateTime initialDate;
  final Future<void> Function(ScheduledEvent event) onSave;

  @override
  State<_EventEditorSheet> createState() => _EventEditorSheetState();
}

class _EventEditorSheetState extends State<_EventEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  late EventCategory _category;
  late DateTime _dueDate;

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.editing?.title ?? '';
    _notesController.text = widget.editing?.notes ?? '';
    _category = widget.editing?.category ?? EventCategory.inspection;
    _dueDate = widget.initialDate;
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
            category: _category,
            dueDate: _dueDate,
            notes: _notesController.text.trim(),
          )
        : ScheduledEvent(
            id: 'evt_${DateTime.now().microsecondsSinceEpoch}',
            title: _titleController.text.trim(),
            category: _category,
            dueDate: _dueDate,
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
                widget.editing == null ? 'New task or event' : 'Edit event',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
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
