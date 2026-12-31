import 'package:material_ui/material_ui.dart';

/// Displays calculation output and recommended tank tier (starter widget).
class CalculationResultCard extends StatelessWidget {
  const CalculationResultCard({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(title),
      ),
    );
  }
}
