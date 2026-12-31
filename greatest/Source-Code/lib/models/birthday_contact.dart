import 'package:material_ui/material_ui.dart';

/// Relationship or group category for a birthday contact.
enum BirthdayCategory {
  family('Family', Icons.family_restroom_outlined),
  friends('Friends', Icons.groups_outlined),
  work('Work', Icons.work_outline),
  vip('VIP', Icons.auto_awesome_outlined);

  const BirthdayCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Follow-up reminder attached to a birthday entry.
class BirthdayReminder {
  const BirthdayReminder({
    required this.id,
    required this.title,
    this.isDone = false,
  });

  final String id;
  final String title;
  final bool isDone;

  BirthdayReminder copyWith({
    String? id,
    String? title,
    bool? isDone,
  }) {
    return BirthdayReminder(
      id: id ?? this.id,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'isDone': isDone,
    };
  }

  factory BirthdayReminder.fromJson(Map<String, dynamic> json) {
    return BirthdayReminder(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      isDone: json['isDone'] == true,
    );
  }
}

/// Immutable birthday contact and celebration record stored locally.
class BirthdayContact {
  const BirthdayContact({
    required this.id,
    required this.name,
    required this.birthDate,
    required this.category,
    required this.createdAt,
    this.giftIdeas = '',
    this.notes = '',
    this.reminders = const <BirthdayReminder>[],
    this.completedMilestoneIds = const <String>[],
    this.isFavorite = false,
  });

  final String id;
  final String name;
  final DateTime birthDate;
  final BirthdayCategory category;
  final DateTime createdAt;
  final String giftIdeas;
  final String notes;
  final List<BirthdayReminder> reminders;
  final List<String> completedMilestoneIds;
  final bool isFavorite;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return 'CB';
    }
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  DateTime nextBirthdayDate(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    var candidate = _safeDate(now.year, birthDate.month, birthDate.day);
    if (candidate.isBefore(today)) {
      candidate = _safeDate(now.year + 1, birthDate.month, birthDate.day);
    }
    return candidate;
  }

  static DateTime _safeDate(int year, int month, int day) {
    if (month == 2 && day == 29 && !_isLeapYear(year)) {
      return DateTime(year, 2, 28);
    }
    return DateTime(year, month, day);
  }

  static bool _isLeapYear(int year) =>
      (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);

  int daysUntilNextBirthday(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return nextBirthdayDate(now).difference(today).inDays;
  }

  int turningAge(DateTime now) {
    final next = nextBirthdayDate(now);
    return (next.year - birthDate.year).clamp(0, 150);
  }

  bool isBirthdayToday(DateTime now) => daysUntilNextBirthday(now) == 0;

  bool isDueSoon(DateTime now, {int withinDays = 14}) =>
      daysUntilNextBirthday(now) <= withinDays;

  String countdownLabel(DateTime now) {
    final days = daysUntilNextBirthday(now);
    if (days == 0) {
      return 'Today!';
    }
    if (days == 1) {
      return 'Tomorrow';
    }
    return 'In $days days';
  }

  BirthdayContact copyWith({
    String? id,
    String? name,
    DateTime? birthDate,
    BirthdayCategory? category,
    DateTime? createdAt,
    String? giftIdeas,
    String? notes,
    List<BirthdayReminder>? reminders,
    List<String>? completedMilestoneIds,
    bool? isFavorite,
  }) {
    return BirthdayContact(
      id: id ?? this.id,
      name: name ?? this.name,
      birthDate: birthDate ?? this.birthDate,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      giftIdeas: giftIdeas ?? this.giftIdeas,
      notes: notes ?? this.notes,
      reminders: reminders ?? this.reminders,
      completedMilestoneIds:
          completedMilestoneIds ?? this.completedMilestoneIds,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'birthDate': DateTime(birthDate.year, birthDate.month, birthDate.day)
          .toIso8601String(),
      'category': category.name,
      'createdAt': createdAt.toIso8601String(),
      'giftIdeas': giftIdeas,
      'notes': notes,
      'reminders': reminders.map((item) => item.toJson()).toList(),
      'completedMilestoneIds': completedMilestoneIds,
      'isFavorite': isFavorite,
    };
  }

  factory BirthdayContact.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category'];
    final rawReminders = json['reminders'];
    final rawMilestones = json['completedMilestoneIds'];

    return BirthdayContact(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Birthday contact',
      birthDate: DateTime.tryParse((json['birthDate'] as String?) ?? '') ??
          DateTime(1998, 1, 1),
      category: BirthdayCategory.values.firstWhere(
        (item) => item.name == rawCategory,
        orElse: () => BirthdayCategory.friends,
      ),
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      giftIdeas: (json['giftIdeas'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
      reminders: rawReminders is List<dynamic>
          ? rawReminders
              .whereType<Map<String, dynamic>>()
              .map(BirthdayReminder.fromJson)
              .toList()
          : const <BirthdayReminder>[],
      completedMilestoneIds: rawMilestones is List<dynamic>
          ? rawMilestones.whereType<String>().toList()
          : const <String>[],
      isFavorite: json['isFavorite'] == true,
    );
  }
}
