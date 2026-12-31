import 'package:material_ui/material_ui.dart';

/// Offline educational topic shown on the Guide screen.
class GuideTopic {
  const GuideTopic({
    required this.id,
    required this.title,
    required this.category,
    required this.summary,
    required this.steps,
    required this.icon,
  });

  final String id;
  final String title;
  final String category;
  final String summary;
  final List<String> steps;
  final IconData icon;
}

/// Maintenance checklist item tracked on the Guide screen.
class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.title,
    required this.season,
    required this.description,
    this.isDone = false,
  });

  final String id;
  final String title;
  final String season;
  final String description;
  final bool isDone;
}
