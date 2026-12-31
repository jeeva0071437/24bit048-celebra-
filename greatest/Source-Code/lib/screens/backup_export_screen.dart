import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/activity_log_entry.dart';
import '../providers/activity_log_controller.dart';
import '../providers/calculations_controller.dart';
import '../providers/checklist_controller.dart';
import '../providers/profile_controller.dart';
import '../providers/scheduled_events_controller.dart';
import '../providers/settings_controller.dart';
import '../services/data_export_service.dart';

/// Offline screen for JSON backup/restore and CSV/PDF exports.
class BackupExportScreen extends StatefulWidget {
  const BackupExportScreen({
    super.key,
    required this.calculationsController,
    required this.settingsController,
    this.eventsController,
    this.checklistController,
    this.profileController,
    this.activityLogController,
  });

  final CalculationsController calculationsController;
  final SettingsController settingsController;
  final ScheduledEventsController? eventsController;
  final ChecklistController? checklistController;
  final ProfileController? profileController;
  final ActivityLogController? activityLogController;

  @override
  State<BackupExportScreen> createState() => _BackupExportScreenState();
}

class _BackupExportScreenState extends State<BackupExportScreen> {
  String? _generatedJson;
  String? _generatedCsv;
  Uint8List? _generatedPdf;

  Future<void> _generateJson() async {
    final jsonText = DataExportService.createJsonBackup(
      calculationsController: widget.calculationsController,
      settingsController: widget.settingsController,
      eventsController: widget.eventsController,
      checklistController: widget.checklistController,
      profileController: widget.profileController,
    );
    setState(() => _generatedJson = jsonText);

    if (widget.settingsController.activityLoggingEnabled) {
      await widget.activityLogController?.record(
        category: ActivityCategory.settings,
        title: 'Exported JSON backup',
        details: '${jsonText.length} bytes',
      );
    }
  }

  Future<void> _generateCsv() async {
    final csv = DataExportService.generateCalculationsCsv(
      widget.calculationsController.calculations,
    );
    setState(() => _generatedCsv = csv);

    if (widget.settingsController.activityLoggingEnabled) {
      await widget.activityLogController?.record(
        category: ActivityCategory.settings,
        title: 'Exported CSV',
        details: '${widget.calculationsController.calculations.length} rows',
      );
    }
  }

  Future<void> _generatePdf() async {
    final bytes = DataExportService.generateReportPdfBytes(
      calculationsController: widget.calculationsController,
      eventsController: widget.eventsController,
      checklistController: widget.checklistController,
      profileController: widget.profileController,
    );
    setState(() => _generatedPdf = bytes);

    if (widget.settingsController.activityLoggingEnabled) {
      await widget.activityLogController?.record(
        category: ActivityCategory.settings,
        title: 'Exported PDF report',
        details: '${bytes.length} bytes',
      );
    }
  }

  Future<void> _copyText(String content, String label) async {
    await Clipboard.setData(ClipboardData(text: content));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$label copied to clipboard')));
  }

  Future<void> _openRestoreDialog() async {
    final controller = TextEditingController();
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Restore from JSON backup'),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Paste a RainWater JSON backup below. Existing estimates, '
                      'events, and preferences in the backup will be restored.',
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: controller,
                      minLines: 4,
                      maxLines: 8,
                      decoration: InputDecoration(
                        hintText: '{"version": 1, "calculations": [...]}',
                        errorText: errorText,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    try {
                      final result =
                          await DataExportService.restoreFromJsonBackup(
                        controller.text,
                        calculationsController: widget.calculationsController,
                        settingsController: widget.settingsController,
                        eventsController: widget.eventsController,
                        checklistController: widget.checklistController,
                        profileController: widget.profileController,
                        activityLogController: widget.activityLogController,
                      );
                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                      }
                      if (mounted) {
                        ScaffoldMessenger.of(this.context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                'Restored ${result.estimatesRestored} estimates & ${result.eventsRestored} events',
                              ),
                            ),
                          );
                      }
                    } on FormatException catch (err) {
                      setDialogState(() => errorText = err.message);
                    }
                  },
                  child: const Text('Restore'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final estimateCount = widget.calculationsController.calculations.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Backup & export')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text(
            'JSON backup & restore',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Create a portable offline snapshot of your estimates, '
                    'tasks, checklists, profile, and preferences.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: _generateJson,
                        icon: const Icon(Icons.data_object),
                        label: const Text('Generate JSON'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openRestoreDialog,
                        icon: const Icon(Icons.restore),
                        label: const Text('Restore JSON'),
                      ),
                    ],
                  ),
                  if (_generatedJson != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SelectableText(
                        _generatedJson!.length > 600
                            ? '${_generatedJson!.substring(0, 600)}...'
                            : _generatedJson!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () =>
                            _copyText(_generatedJson!, 'JSON backup'),
                        icon: const Icon(Icons.copy, size: 18),
                        label: Text('Copy JSON (${_generatedJson!.length} B)'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'CSV export',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Export $estimateCount saved ${estimateCount == 1 ? 'estimate' : 'estimates'} '
                    'as RFC-4180 CSV for spreadsheets.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.tonalIcon(
                      onPressed: _generateCsv,
                      icon: const Icon(Icons.table_chart_outlined),
                      label: const Text('Export CSV'),
                    ),
                  ),
                  if (_generatedCsv != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SelectableText(
                        _generatedCsv!.length > 600
                            ? '${_generatedCsv!.substring(0, 600)}...'
                            : _generatedCsv!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _copyText(_generatedCsv!, 'CSV export'),
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Copy CSV'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'PDF report export',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Build an offline PDF 1.4 summary report with yield KPIs, '
                    'estimates, and scheduled tasks.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.tonalIcon(
                      onPressed: _generatePdf,
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('Export PDF'),
                    ),
                  ),
                  if (_generatedPdf != null) ...[
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.check_circle_outline,
                        color: colors.primary,
                      ),
                      title: const Text('PDF 1.4 report ready'),
                      subtitle: Text('${_generatedPdf!.length} bytes generated'),
                      trailing: TextButton.icon(
                        onPressed: () => _copyText(
                          base64Encode(_generatedPdf!),
                          'PDF (Base64)',
                        ),
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Copy Base64'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
