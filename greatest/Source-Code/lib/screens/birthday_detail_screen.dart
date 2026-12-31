import 'package:material_ui/material_ui.dart';

import '../models/birthday_contact.dart';
import '../providers/birthdays_controller.dart';
import '../providers/scheduled_events_controller.dart';
import '../utils/formatters.dart';
import '../widgets/kpi_stat_card.dart';
import 'birthday_form_screen.dart';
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

/// Birthday detail page with notes, reminders, gift/celebration ideas, and milestones.
class BirthdayDetailScreen extends StatefulWidget {
  const BirthdayDetailScreen({
    super.key,
    required this.birthdayId,
    required this.birthdaysController,
    this.eventsController,
    this.onDelete,
    this.referenceDate,
  });

  final String birthdayId;
  final BirthdaysController birthdaysController;
  final ScheduledEventsController? eventsController;
  final VoidCallback? onDelete;
  final DateTime? referenceDate;

  static const List<_MilestoneSpec> _milestones = <_MilestoneSpec>[
    _MilestoneSpec(
      id: 'gift_picked',
      title: 'Gift chosen',
      subtitle: 'Picked a thoughtful present or experience',
    ),
    _MilestoneSpec(
      id: 'card_written',
      title: 'Card signed',
      subtitle: 'Wrote a personal birthday message',
    ),
    _MilestoneSpec(
      id: 'cake_ordered',
      title: 'Cake & treat planned',
      subtitle: 'Confirmed flavor, candles, or dinner spot',
    ),
    _MilestoneSpec(
      id: 'wishes_sent',
      title: 'Celebrated & wished',
      subtitle: 'Shared wishes, photos, or party moment',
    ),
  ];

  @override
  State<BirthdayDetailScreen> createState() => _BirthdayDetailScreenState();
}

class _BirthdayDetailScreenState extends State<BirthdayDetailScreen> {
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _reminderController = TextEditingController();
  bool _notesInitialized = false;

  @override
  void dispose() {
    _notesController.dispose();
    _reminderController.dispose();
    super.dispose();
  }

  List<_IdeaSpec> _buildIdeas(BirthdayContact birthday, DateTime now) {
    final ideas = <_IdeaSpec>[];
    final turning = birthday.turningAge(now);

    if (birthday.giftIdeas.trim().isNotEmpty) {
      ideas.add(
        _IdeaSpec(
          icon: Icons.card_giftcard_outlined,
          title: 'Saved gift ideas',
          description: birthday.giftIdeas,
        ),
      );
    } else {
      ideas.add(
        const _IdeaSpec(
          icon: Icons.card_giftcard_outlined,
          title: 'Jot down gift ideas early',
          description:
              'Edit this contact to save wishlists, sizes, or favorite treats.',
        ),
      );
    }

    if (turning % 10 == 0 || turning == 18 || turning == 21 || turning == 25) {
      ideas.add(
        _IdeaSpec(
          icon: Icons.auto_awesome_outlined,
          title: 'Milestone $turning celebration',
          description:
              'Plan a keepsake photo collage, group dinner, or surprise video toast.',
        ),
      );
    }

    switch (birthday.category) {
      case BirthdayCategory.family:
        ideas.add(
          const _IdeaSpec(
            icon: Icons.family_restroom_outlined,
            title: 'Family dinner & memory jar',
            description:
                'Cook their favorite meal and have everyone drop a favorite memory note.',
          ),
        );
      case BirthdayCategory.friends:
        ideas.add(
          const _IdeaSpec(
            icon: Icons.groups_outlined,
            title: 'Game night or coffee hangout',
            description:
                'Coordinate a casual group meetup with a shared playlist.',
          ),
        );
      case BirthdayCategory.work:
        ideas.add(
          const _IdeaSpec(
            icon: Icons.work_outline,
            title: 'Team card & treat break',
            description:
                'Circulate a team card and bring coffee or pastries for a quick break.',
          ),
        );
      case BirthdayCategory.vip:
        ideas.add(
          const _IdeaSpec(
            icon: Icons.celebration_outlined,
            title: 'Experience gift & handwritten note',
            description:
                'Pair concert, spa, or travel vouchers with a heartfelt letter.',
          ),
        );
    }

    return ideas;
  }

  Future<void> _saveNotes() async {
    await widget.birthdaysController.updateNotes(
      widget.birthdayId,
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
    await widget.birthdaysController.addReminder(widget.birthdayId, text);
    _reminderController.clear();
  }

  void _handleDelete() {
    Navigator.of(context).pop();
    if (widget.onDelete != null) {
      widget.onDelete!();
    } else {
      widget.birthdaysController.removeById(widget.birthdayId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final controller = widget.birthdaysController;
    final eventsController = widget.eventsController;
    final now = widget.referenceDate ?? DateTime.now();
    final listenable = eventsController == null
        ? controller
        : Listenable.merge(<Listenable>[controller, eventsController]);

    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final birthday = controller.findById(widget.birthdayId);
        if (birthday == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Birthday details')),
            body: const Center(child: Text('Birthday no longer available')),
          );
        }

        if (!_notesInitialized) {
          _notesController.text = birthday.notes;
          _notesInitialized = true;
        }

        final ideas = _buildIdeas(birthday, now);
        final completedCount = BirthdayDetailScreen._milestones
            .where((m) => birthday.completedMilestoneIds.contains(m.id))
            .length;
        final totalMilestones = BirthdayDetailScreen._milestones.length;
        final progress = completedCount / totalMilestones;

        return Scaffold(
          appBar: AppBar(
            title: Text(birthday.name),
            actions: [
              IconButton(
                tooltip: birthday.isFavorite
                    ? 'Remove favorite'
                    : 'Add to favorites',
                onPressed: () => controller.toggleFavorite(birthday.id),
                icon: Icon(
                  birthday.isFavorite
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: birthday.isFavorite
                      ? colors.tertiary
                      : colors.onSurfaceVariant,
                ),
              ),
              IconButton(
                tooltip: 'Edit birthday',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => BirthdayFormScreen(
                        birthdaysController: controller,
                        editingBirthday: birthday,
                        referenceDate: widget.referenceDate,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete birthday',
                onPressed: _handleDelete,
                icon: Icon(Icons.delete_outline, color: colors.error),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Text(
                '${birthday.category.label} • Born ${AppFormatters.formatFullDate(birthday.birthDate)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.hourglass_bottom_outlined,
                      label: 'Countdown',
                      value: birthday.countdownLabel(now),
                      subtitle: AppFormatters.formatShortDate(
                        birthday.nextBirthdayDate(now),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.cake_outlined,
                      label: 'Turning',
                      value: '${birthday.turningAge(now)}',
                      subtitle: 'Next birthday age',
                    ),
                  ),
                ],
              ),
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
                              'Add cake preferences, party notes, or sizes...',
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
                                hintText: 'Add a birthday reminder...',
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
                      if (birthday.reminders.isEmpty)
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
                        ...birthday.reminders.map(
                          (reminder) => CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: reminder.isDone,
                            onChanged: (_) => controller.toggleReminder(
                              birthday.id,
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
                                birthday.id,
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
                  children: BirthdayDetailScreen._milestones
                      .map(
                        (milestone) => CheckboxListTile(
                          value: birthday.completedMilestoneIds
                              .contains(milestone.id),
                          onChanged: (_) => controller.toggleMilestone(
                            birthday.id,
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
                        'Linked celebration tasks',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => EventEditorSheet(
                            initialDate: DateTime(now.year, now.month, now.day),
                            initialLinkedBirthdayId: birthday.id,
                            availableBirthdays: controller.birthdays,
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
                          eventsController.eventsForBirthday(birthday.id);
                      if (linked.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'No celebration tasks linked to ${birthday.name} yet.',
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
                                  '${event.kind.label} • ${event.priority.label} priority • ${event.countdownLabel(now)}',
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
                  'Delete birthday',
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
