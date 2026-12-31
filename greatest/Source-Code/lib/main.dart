import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'providers/activity_log_controller.dart';
import 'providers/calculations_controller.dart';
import 'providers/checklist_controller.dart';
import 'providers/profile_controller.dart';
import 'providers/scheduled_events_controller.dart';
import 'providers/settings_controller.dart';
import 'services/local_storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final storage = LocalStorageService(preferences);

  final activityLogController = ActivityLogController(storage: storage);
  final settingsController = SettingsController(
    storage: storage,
    activityLog: activityLogController,
  );
  final calculationsController = CalculationsController(
    storage: storage,
    activityLog: activityLogController,
  );
  final checklistController = ChecklistController(
    storage: storage,
    activityLog: activityLogController,
  );
  final eventsController = ScheduledEventsController(
    storage: storage,
    activityLog: activityLogController,
  );
  final profileController = ProfileController(
    storage: storage,
    activityLog: activityLogController,
  );

  await Future.wait<void>(<Future<void>>[
    activityLogController.load(),
    settingsController.load(),
    calculationsController.load(),
    checklistController.load(),
    eventsController.load(),
    profileController.load(),
  ]);

  runApp(
    RainWaterApp(
      settingsController: settingsController,
      calculationsController: calculationsController,
      checklistController: checklistController,
      eventsController: eventsController,
      activityLogController: activityLogController,
      profileController: profileController,
    ),
  );
}
