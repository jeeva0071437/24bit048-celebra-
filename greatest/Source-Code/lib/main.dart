import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'providers/settings_controller.dart';
import 'services/local_storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final settingsController = SettingsController(
    storage: LocalStorageService(preferences),
  );
  await settingsController.load();

  runApp(RainWaterApp(settingsController: settingsController));
}
