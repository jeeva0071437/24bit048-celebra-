import 'package:material_ui/material_ui.dart';

import '../models/harvest_calculation.dart';
import '../models/user_profile.dart';
import '../providers/calculations_controller.dart';
import '../providers/checklist_controller.dart';
import '../providers/profile_controller.dart';
import '../providers/scheduled_events_controller.dart';
import '../services/app_statistics_service.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';
import '../widgets/kpi_stat_card.dart';
import 'statistics_screen.dart';

/// Offline local profile with editable personal details and app statistics.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.profileController,
    required this.calculationsController,
    this.eventsController,
    this.checklistController,
    this.unitSystem = UnitSystem.metric,
    this.referenceDate,
  });

  final ProfileController profileController;
  final CalculationsController calculationsController;
  final ScheduledEventsController? eventsController;
  final ChecklistController? checklistController;
  final UnitSystem unitSystem;
  final DateTime? referenceDate;

  String _percent(double value) => '${(value * 100).round()}%';

  Future<void> _openEditor(BuildContext context, UserProfile profile) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ProfileEditorSheet(
        profile: profile,
        onSave: (updated) async {
          await profileController.saveProfile(updated);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Profile saved locally')),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final listenables = <Listenable>[
      profileController,
      calculationsController,
      ?eventsController,
      ?checklistController,
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Local profile'),
        actions: [
          IconButton(
            tooltip: 'Edit profile',
            onPressed: () => _openEditor(context, profileController.profile),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge(listenables),
        builder: (context, _) {
          final profile = profileController.profile;
          final stats = AppStatisticsService.compute(
            calculationsController: calculationsController,
            eventsController: eventsController,
            checklistController: checklistController,
            now: referenceDate,
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: colors.primaryContainer,
                        foregroundColor: colors.onPrimaryContainer,
                        child: Text(
                          profile.initials,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        profile.displayName,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (profile.householdName.isNotEmpty ||
                          profile.location.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          <String>[
                            if (profile.householdName.isNotEmpty)
                              profile.householdName,
                            if (profile.location.isNotEmpty) profile.location,
                          ].join(' • '),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (profile.bio.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          profile.bio,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      FilledButton.tonalIcon(
                        onPressed: () => _openEditor(context, profile),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit profile'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Household defaults',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.groups_outlined,
                        color: colors.primary,
                      ),
                      title: const Text('Household size'),
                      trailing: Text(
                        '${profile.householdSize} ${profile.householdSize == 1 ? 'person' : 'people'}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.water_drop_outlined,
                        color: colors.primary,
                      ),
                      title: const Text('Daily target per person'),
                      trailing: Text(
                        AppFormatters.formatVolume(
                          profile.dailyTargetLiters,
                          unitSystem,
                        ),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.cloud_off_outlined,
                        color: colors.primary,
                      ),
                      title: const Text('Privacy'),
                      subtitle: const Text('Stored locally • No login required'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Personal statistics',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => StatisticsScreen(
                            calculationsController: calculationsController,
                            eventsController: eventsController,
                            checklistController: checklistController,
                            unitSystem: unitSystem,
                            referenceDate: referenceDate,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.bar_chart_outlined, size: 18),
                    label: const Text('Full report'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.layers_outlined,
                      label: 'Estimates',
                      value: '${stats.totalEstimates}',
                      subtitle: '${stats.favoriteEstimates} starred',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.water_drop_outlined,
                      label: 'Total yield',
                      value: AppFormatters.formatVolume(
                        stats.totalYieldLiters,
                        unitSystem,
                      ),
                      subtitle: 'Saved potential',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.task_alt_outlined,
                      label: 'Task rate',
                      value: _percent(stats.taskCompletionRate),
                      subtitle:
                          '${stats.tasksCompleted}/${stats.tasksCount} done',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: KpiStatCard(
                      icon: Icons.checklist_outlined,
                      label: 'Checklist',
                      value: _percent(stats.checklistCompletionRate),
                      subtitle:
                          '${stats.checklistCompleted}/${stats.checklistTotal} done',
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ProfileEditorSheet extends StatefulWidget {
  const _ProfileEditorSheet({
    required this.profile,
    required this.onSave,
  });

  final UserProfile profile;
  final Future<void> Function(UserProfile updated) onSave;

  @override
  State<_ProfileEditorSheet> createState() => _ProfileEditorSheetState();
}

class _ProfileEditorSheetState extends State<_ProfileEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _householdController;
  late final TextEditingController _locationController;
  late final TextEditingController _sizeController;
  late final TextEditingController _dailyTargetController;
  late final TextEditingController _bioController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.displayName);
    _householdController =
        TextEditingController(text: widget.profile.householdName);
    _locationController = TextEditingController(text: widget.profile.location);
    _sizeController =
        TextEditingController(text: '${widget.profile.householdSize}');
    _dailyTargetController = TextEditingController(
      text: widget.profile.dailyTargetLiters.toStringAsFixed(0),
    );
    _bioController = TextEditingController(text: widget.profile.bio);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _householdController.dispose();
    _locationController.dispose();
    _sizeController.dispose();
    _dailyTargetController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final updated = widget.profile.copyWith(
      displayName: _nameController.text.trim(),
      householdName: _householdController.text.trim(),
      location: _locationController.text.trim(),
      householdSize: int.parse(_sizeController.text.trim()),
      dailyTargetLiters: double.parse(_dailyTargetController.text.trim()),
      bio: _bioController.text.trim(),
    );
    await widget.onSave(updated);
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
              Text('Edit local profile', style: theme.textTheme.titleLarge),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Display name',
                  hintText: 'e.g. Asha Patel',
                ),
                validator: (value) => AppValidators.requiredText(
                  value,
                  fieldName: 'your display name',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _householdController,
                decoration: const InputDecoration(
                  labelText: 'Household name (optional)',
                  hintText: 'e.g. Green Villa',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'City / region (optional)',
                  hintText: 'e.g. Coimbatore',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _sizeController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Household size',
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        final parsed = int.tryParse(trimmed);
                        if (parsed == null || parsed <= 0 || parsed > 100) {
                          return 'Enter 1–100';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _dailyTargetController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Daily target (L)',
                      ),
                      validator: (value) => AppValidators.positiveNumber(
                        value,
                        fieldName: 'daily target',
                        maxValue: 5000,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bioController,
                minLines: 2,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes / bio (optional)',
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
                      child: const Text('Save profile'),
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
