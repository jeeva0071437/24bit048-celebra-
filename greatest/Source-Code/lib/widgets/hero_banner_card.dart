import 'package:material_ui/material_ui.dart';

/// Reusable gradient dashboard hero banner card styled with active ColorScheme.
class HeroBannerCard extends StatelessWidget {
  const HeroBannerCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final startColor = colors.brightness == Brightness.dark
        ? colors.primaryContainer
        : colors.primary;
    final endColor = colors.brightness == Brightness.dark
        ? colors.tertiaryContainer
        : colors.tertiary;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[startColor, endColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: child,
    );
  }
}
