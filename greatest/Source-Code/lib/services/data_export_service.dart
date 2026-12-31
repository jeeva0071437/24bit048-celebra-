import 'dart:convert';
import 'dart:typed_data';

import '../models/activity_log_entry.dart';
import '../models/app_settings.dart';
import '../models/birthday_contact.dart';
import '../models/guide_topic.dart';
import '../models/scheduled_event.dart';
import '../models/user_profile.dart';
import '../providers/activity_log_controller.dart';
import '../providers/birthdays_controller.dart';
import '../providers/checklist_controller.dart';
import '../providers/profile_controller.dart';
import '../providers/scheduled_events_controller.dart';
import '../providers/settings_controller.dart';
import 'app_statistics_service.dart';

/// Summary returned after restoring a JSON backup.
class BackupRestoreResult {
  const BackupRestoreResult({
    required this.birthdaysRestored,
    required this.eventsRestored,
    required this.checklistItemsRestored,
  });

  final int birthdaysRestored;
  final int eventsRestored;
  final int checklistItemsRestored;
}

/// Offline JSON backup/restore and CSV/PDF export helpers for Celebra.
abstract final class DataExportService {
  static const int backupSchemaVersion = 1;

  static String createJsonBackup({
    required BirthdaysController birthdaysController,
    required SettingsController settingsController,
    ScheduledEventsController? eventsController,
    ChecklistController? checklistController,
    ProfileController? profileController,
    DateTime? exportedAt,
  }) {
    final timestamp = exportedAt ?? DateTime.now();
    final payload = <String, dynamic>{
      'app': 'celebra',
      'version': backupSchemaVersion,
      'exportedAt': timestamp.toIso8601String(),
      'settings': settingsController.settings.toJson(),
      if (profileController != null)
        'profile': profileController.profile.toJson(),
      'birthdays': birthdaysController.birthdays
          .map((item) => item.toJson())
          .toList(),
      if (eventsController != null)
        'events':
            eventsController.events.map((item) => item.toJson()).toList(),
      if (checklistController != null)
        'checklist': <String, dynamic>{
          'completedIds': checklistController.completedIds.toList(),
          'customItems': checklistController.customItems
              .map(
                (item) => <String, dynamic>{
                  'id': item.id,
                  'title': item.title,
                  'season': item.season,
                  'description': item.description,
                },
              )
              .toList(),
        },
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static Future<BackupRestoreResult> restoreFromJsonBackup(
    String rawJson, {
    required BirthdaysController birthdaysController,
    required SettingsController settingsController,
    ScheduledEventsController? eventsController,
    ChecklistController? checklistController,
    ProfileController? profileController,
    ActivityLogController? activityLogController,
  }) async {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Backup JSON is empty.');
    }

    final decoded = jsonDecode(trimmed);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup root must be a JSON object.');
    }

    final hasKnownSection = decoded.containsKey('birthdays') ||
        decoded.containsKey('events') ||
        decoded.containsKey('settings') ||
        decoded.containsKey('profile') ||
        decoded.containsKey('checklist');
    if (!hasKnownSection) {
      throw const FormatException(
        'JSON does not contain any recognizable Celebra backup sections.',
      );
    }

    var birthdaysCount = 0;
    var eventsCount = 0;
    var checklistCount = 0;

    final rawSettings = decoded['settings'];
    if (rawSettings is Map<String, dynamic>) {
      await settingsController.replaceAll(AppSettings.fromJson(rawSettings));
    }

    final rawProfile = decoded['profile'];
    if (rawProfile is Map<String, dynamic> && profileController != null) {
      await profileController.saveProfile(UserProfile.fromJson(rawProfile));
    }

    final rawBirthdays = decoded['birthdays'];
    if (rawBirthdays is List<dynamic>) {
      final parsed = rawBirthdays
          .whereType<Map<String, dynamic>>()
          .map(BirthdayContact.fromJson)
          .toList();
      await birthdaysController.replaceAll(parsed);
      birthdaysCount = parsed.length;
    }

    final rawEvents = decoded['events'];
    if (rawEvents is List<dynamic> && eventsController != null) {
      final parsed = rawEvents
          .whereType<Map<String, dynamic>>()
          .map(ScheduledEvent.fromJson)
          .toList();
      await eventsController.replaceAll(parsed);
      eventsCount = parsed.length;
    }

    final rawChecklist = decoded['checklist'];
    if (rawChecklist is Map<String, dynamic> && checklistController != null) {
      final rawCompleted = rawChecklist['completedIds'];
      final rawCustom = rawChecklist['customItems'];

      final completedIds = rawCompleted is List<dynamic>
          ? rawCompleted.whereType<String>().toSet()
          : <String>{};
      final customItems = rawCustom is List<dynamic>
          ? rawCustom
              .whereType<Map<String, dynamic>>()
              .map(
                (item) => ChecklistItem(
                  id: (item['id'] as String?) ?? '',
                  title: (item['title'] as String?) ?? '',
                  season: (item['season'] as String?) ?? 'Party Prep',
                  description: (item['description'] as String?) ?? '',
                ),
              )
              .where((item) => item.id.isNotEmpty && item.title.isNotEmpty)
              .toList()
          : <ChecklistItem>[];

      await checklistController.replaceAll(
        completedIds: completedIds,
        customItems: customItems,
      );
      checklistCount = completedIds.length;
    }

    if (settingsController.activityLoggingEnabled) {
      await activityLogController?.record(
        category: ActivityCategory.settings,
        title: 'Restored JSON backup',
        details: '$birthdaysCount birthdays, $eventsCount events',
      );
    }

    return BackupRestoreResult(
      birthdaysRestored: birthdaysCount,
      eventsRestored: eventsCount,
      checklistItemsRestored: checklistCount,
    );
  }

  static String generateBirthdaysCsv(
    List<BirthdayContact> birthdays, {
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final buffer = StringBuffer()
      ..writeln(
        'id,name,birthDate,category,daysUntilNext,turningAge,isFavorite,giftIdeas,notes',
      );

    for (final item in birthdays) {
      final dateStr =
          '${item.birthDate.year.toString().padLeft(4, '0')}-${item.birthDate.month.toString().padLeft(2, '0')}-${item.birthDate.day.toString().padLeft(2, '0')}';
      final cells = <String>[
        item.id,
        item.name,
        dateStr,
        item.category.label,
        '${item.daysUntilNextBirthday(ref)}',
        '${item.turningAge(ref)}',
        item.isFavorite ? 'true' : 'false',
        item.giftIdeas,
        item.notes,
      ];
      buffer.writeln(cells.map(_escapeCsvCell).join(','));
    }

    return buffer.toString();
  }

  static String _escapeCsvCell(String value) {
    final needsQuotes = value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) {
      return value;
    }
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  static Uint8List generateReportPdfBytes({
    required BirthdaysController birthdaysController,
    ScheduledEventsController? eventsController,
    ChecklistController? checklistController,
    ProfileController? profileController,
    DateTime? exportedAt,
  }) {
    final now = exportedAt ?? DateTime.now();
    final stats = AppStatisticsService.compute(
      birthdaysController: birthdaysController,
      eventsController: eventsController,
      checklistController: checklistController,
      now: now,
    );
    final profileName = profileController?.profile.displayName ?? 'Celebra Host';

    final lines = <String>[
      'Celebra - Offline Birthday & Celebration Report',
      'Generated: ${now.toIso8601String()}',
      'Profile: $profileName',
      '------------------------------------------------------------',
      'Birthdays: ${stats.totalBirthdays} (${stats.favoriteBirthdays} starred, ${stats.upcomingWithin30Days} in 30 days)',
      'Tasks Done: ${stats.tasksCompleted}/${stats.tasksCount} | Milestones Done: ${stats.milestonesCompleted}/${stats.milestonesCount}',
      'Checklist Completed: ${stats.checklistCompleted}/${stats.checklistTotal}',
      '------------------------------------------------------------',
      'Upcoming Birthdays:',
      if (birthdaysController.birthdays.isEmpty)
        '  (none)'
      else
        ...birthdaysController.sortedBySoonest(now: now).take(15).map(
              (b) =>
                  '  - ${b.name} (${b.category.label}) | ${b.countdownLabel(now)} | Turning ${b.turningAge(now)}',
            ),
    ];

    if (eventsController != null && eventsController.events.isNotEmpty) {
      lines
        ..add('------------------------------------------------------------')
        ..add('Celebration Tasks & Milestones:');
      for (final evt in eventsController.events.take(12)) {
        final dateStr =
            '${evt.dueDate.year}-${evt.dueDate.month.toString().padLeft(2, '0')}-${evt.dueDate.day.toString().padLeft(2, '0')}';
        lines.add(
          '  - [${evt.status.label}] ${evt.title} ($dateStr, ${evt.priority.label})',
        );
      }
    }

    final streamBuffer = StringBuffer()
      ..writeln('BT')
      ..writeln('/F1 10 Tf')
      ..writeln('14 TL')
      ..writeln('48 760 Td');
    for (var i = 0; i < lines.length; i++) {
      final safe = _escapePdfText(lines[i]);
      if (i == 0) {
        streamBuffer.writeln('($safe) Tj');
      } else {
        streamBuffer.writeln('T* ($safe) Tj');
      }
    }
    streamBuffer.writeln('ET');

    final streamContent = streamBuffer.toString();
    final streamLength = utf8.encode(streamContent).length;

    final objects = <String>[
      '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n',
      '2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n',
      '3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>\nendobj\n',
      '4 0 obj\n<< /Length $streamLength >>\nstream\n$streamContent\nendstream\nendobj\n',
      '5 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n',
    ];

    final pdf = StringBuffer()..write('%PDF-1.4\n');
    final offsets = <int>[];
    for (final obj in objects) {
      offsets.add(utf8.encode(pdf.toString()).length);
      pdf.write(obj);
    }

    final xrefOffset = utf8.encode(pdf.toString()).length;
    pdf
      ..write('xref\n')
      ..write('0 ${objects.length + 1}\n')
      ..write('0000000000 65535 f \n');
    for (final offset in offsets) {
      pdf.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
    }
    pdf
      ..write('trailer\n')
      ..write('<< /Size ${objects.length + 1} /Root 1 0 R >>\n')
      ..write('startxref\n')
      ..write('$xrefOffset\n')
      ..write('%%EOF\n');

    return Uint8List.fromList(utf8.encode(pdf.toString()));
  }

  static String _escapePdfText(String input) {
    final ascii = input.replaceAll(RegExp(r'[^\x20-\x7E]'), '?');
    return ascii
        .replaceAll('\\', '\\\\')
        .replaceAll('(', '\\(')
        .replaceAll(')', '\\)');
  }
}
