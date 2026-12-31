import 'package:flutter/foundation.dart';

/// Starter state controller for Guide maintenance checklist progress.
class ChecklistController extends ChangeNotifier {
  final Set<String> _completedIds = <String>{};

  Set<String> get completedIds => Set<String>.unmodifiable(_completedIds);

  bool isCompleted(String itemId) => _completedIds.contains(itemId);

  void toggle(String itemId) {
    if (!_completedIds.add(itemId)) {
      _completedIds.remove(itemId);
    }
    notifyListeners();
  }
}
