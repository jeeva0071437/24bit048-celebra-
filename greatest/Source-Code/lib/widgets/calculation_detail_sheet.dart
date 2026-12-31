import 'package:material_ui/material_ui.dart';

/// Bottom sheet displaying a saved calculation breakdown (starter widget).
class CalculationDetailSheet extends StatelessWidget {
  const CalculationDetailSheet({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}
