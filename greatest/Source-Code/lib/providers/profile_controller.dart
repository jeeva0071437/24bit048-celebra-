import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/app_constants.dart';
import '../models/activity_log_entry.dart';
import '../models/user_profile.dart';
import '../services/local_storage_service.dart';
import 'activity_log_controller.dart';

/// State controller for the offline local profile.
class ProfileController extends ChangeNotifier {
  ProfileController({this._storage, this._activityLog});

  final LocalStorageService? _storage;
  final ActivityLogController? _activityLog;
  UserProfile _profile = const UserProfile();

  UserProfile get profile => _profile;

  Future<void> load() async {
    final raw = _storage?.readString(AppConstants.profileStorageKey);
    if (raw == null || raw.isEmpty) {
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _profile = UserProfile.fromJson(decoded);
        notifyListeners();
      }
    } on FormatException {
      _profile = const UserProfile();
    }
  }

  Future<void> saveProfile(UserProfile updated) async {
    _profile = updated;
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.settings,
      title: 'Updated local profile',
      details: updated.displayName,
    );
  }

  Future<void> resetProfile() async {
    _profile = const UserProfile();
    notifyListeners();
    await _persist();
    await _activityLog?.record(
      category: ActivityCategory.settings,
      title: 'Reset local profile',
    );
  }

  Future<void> _persist() async {
    final storage = _storage;
    if (storage == null) {
      return;
    }
    await storage.writeString(
      AppConstants.profileStorageKey,
      jsonEncode(_profile.toJson()),
    );
  }
}
