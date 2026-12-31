import 'package:material_ui/material_ui.dart';

import '../models/birthday_contact.dart';
import '../providers/birthdays_controller.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';
import '../widgets/theme_mode_sheet.dart';
import 'birthday_detail_screen.dart';

/// Validated birthday add/edit form with live countdown preview and local storage.
class BirthdayFormScreen extends StatefulWidget {
  const BirthdayFormScreen({
    super.key,
    required this.birthdaysController,
    this.editingBirthday,
    this.themeMode = ThemeMode.system,
    this.onOpenThemeSettings,
    this.referenceDate,
  });

  final BirthdaysController birthdaysController;
  final BirthdayContact? editingBirthday;
  final ThemeMode themeMode;
  final VoidCallback? onOpenThemeSettings;
  final DateTime? referenceDate;

  @override
  State<BirthdayFormScreen> createState() => _BirthdayFormScreenState();
}

class _BirthdayFormScreenState extends State<BirthdayFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _giftController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  DateTime? _birthDate;
  BirthdayCategory _category = BirthdayCategory.friends;
  bool _isFavorite = false;
  bool _submittedOnce = false;

  bool get _isEditing => widget.editingBirthday != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.editingBirthday;
    if (existing != null) {
      _nameController.text = existing.name;
      _giftController.text = existing.giftIdeas;
      _notesController.text = existing.notes;
      _birthDate = existing.birthDate;
      _category = existing.category;
      _isFavorite = existing.isFavorite;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _giftController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = widget.referenceDate ?? DateTime.now();
    final initial = _birthDate ?? DateTime(now.year - 25, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _birthDate = picked);
    }
  }

  Future<void> _saveBirthday() async {
    setState(() => _submittedOnce = true);
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!formValid || _birthDate == null) {
      return;
    }

    final existing = widget.editingBirthday;
    if (existing != null) {
      final updated = existing.copyWith(
        name: _nameController.text.trim(),
        birthDate: _birthDate,
        category: _category,
        giftIdeas: _giftController.text.trim(),
        notes: _notesController.text.trim(),
        isFavorite: _isFavorite,
      );
      await widget.birthdaysController.updateBirthday(updated);
      if (!mounted) {
        return;
      }
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text('Updated "${updated.name}"')),
      );
      return;
    }

    final created = BirthdayContact(
      id: 'bday_${DateTime.now().microsecondsSinceEpoch}',
      name: _nameController.text.trim(),
      birthDate: _birthDate!,
      category: _category,
      createdAt: DateTime.now(),
      giftIdeas: _giftController.text.trim(),
      notes: _notesController.text.trim(),
      isFavorite: _isFavorite,
    );

    await widget.birthdaysController.add(created);
    if (!mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Saved "${created.name}"'),
        action: SnackBarAction(
          label: 'View',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BirthdayDetailScreen(
                  birthdayId: created.id,
                  birthdaysController: widget.birthdaysController,
                  onDelete: () =>
                      widget.birthdaysController.removeById(created.id),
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
    _nameController.clear();
    _giftController.clear();
    _notesController.clear();
    setState(() {
      _birthDate = null;
      _category = BirthdayCategory.friends;
      _isFavorite = false;
      _submittedOnce = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final now = widget.referenceDate ?? DateTime.now();

    final preview = _birthDate == null
        ? null
        : BirthdayContact(
            id: 'preview',
            name: _nameController.text.trim().isEmpty
                ? 'Birthday preview'
                : _nameController.text.trim(),
            birthDate: _birthDate!,
            category: _category,
            createdAt: now,
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit birthday' : 'Add birthday'),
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
              : const PageStorageKey<String>('birthday_form'),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Full name',
                hintText: 'e.g. Asha Patel',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (value) => AppValidators.requiredText(
                value,
                fieldName: 'a name',
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _pickBirthDate,
              icon: const Icon(Icons.cake_outlined),
              label: Text(
                _birthDate == null
                    ? 'Select birth date'
                    : 'Birth date: ${AppFormatters.formatFullDate(_birthDate!)}',
              ),
            ),
            if (_submittedOnce && _birthDate == null)
              Padding(
                padding: const EdgeInsets.only(left: 12, top: 6),
                child: Text(
                  'Select a birth date',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.error,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Text(
              'Group / relationship',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: BirthdayCategory.values
                  .map(
                    (category) => ChoiceChip(
                      avatar: Icon(category.icon, size: 18),
                      label: Text(category.label),
                      selected: _category == category,
                      onSelected: (_) => setState(() => _category = category),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            Card(
              child: SwitchListTile(
                value: _isFavorite,
                onChanged: (value) => setState(() => _isFavorite = value),
                title: const Text('Mark as favourite contact'),
                subtitle: const Text(
                  'Pin this birthday for quick filtering',
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _giftController,
              minLines: 1,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Gift ideas (optional)',
                hintText: 'e.g. Photo album, ceramic mug, concert tickets',
                prefixIcon: Icon(Icons.card_giftcard_outlined),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Celebration notes (optional)',
                hintText: 'Favorite cake flavor, party preferences, or reminders',
              ),
            ),
            if (preview != null) ...[
              const SizedBox(height: 20),
              Card(
                color: colors.primaryContainer.withValues(alpha: 0.45),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        child: Text(preview.initials),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              preview.countdownLabel(now),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colors.primary,
                              ),
                            ),
                            Text(
                              'Turning ${preview.turningAge(now)} on ${AppFormatters.formatFullDate(preview.nextBirthdayDate(now))}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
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
                    onPressed: _saveBirthday,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(
                      _isEditing ? 'Update birthday' : 'Save birthday',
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
