import '../models/guide_topic.dart';

/// Provides offline rainwater harvesting guide topics and checklists.
abstract final class GuideContentService {
  static const List<GuideTopic> topics = <GuideTopic>[];

  static const List<ChecklistItem> defaultChecklist = <ChecklistItem>[];
}
