import 'package:material_ui/material_ui.dart';

/// Bottom sheet for selecting theme mode and unit system (starter widget).
class ThemeModeSheet extends StatelessWidget {
  const ThemeModeSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(20),
      child: Text('Display & unit preferences'),
    );
  }
}
