import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'providers/calculations_controller.dart';
import 'providers/checklist_controller.dart';
import 'providers/scheduled_events_controller.dart';
import 'providers/settings_controller.dart';
import 'services/local_storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final storage = LocalStorageService(preferences);

  final settingsController = SettingsController(storage: storage);
  final calculationsController = CalculationsController(storage: storage);
  final checklistController = ChecklistController(storage: storage);
  final eventsController = ScheduledEventsController(storage: storage);
  await Future.wait<void>(<Future<void>>[
    settingsController.load(),
    calculationsController.load(),
    checklistController.load(),
    eventsController.load(),
  ]);

  runApp(
    RainWaterApp(
      settingsController: settingsController,
      calculationsController: calculationsController,
      checklistController: checklistController,
      eventsController: eventsController,
    ),
  );
}
