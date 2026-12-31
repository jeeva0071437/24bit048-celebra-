import 'package:material_ui/material_ui.dart';

/// Reusable dashboard hero banner card (starter widget).
class HeroBannerCard extends StatelessWidget {
  const HeroBannerCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: child,
      ),
    );
  }
}
