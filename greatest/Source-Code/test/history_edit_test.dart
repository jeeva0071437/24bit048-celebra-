import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/providers/calculations_controller.dart';
import 'package:rainwater_calculator/screens/history_screen.dart';
import 'package:rainwater_calculator/services/local_storage_service.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('updateCalculation persists edited fields while keeping metadata',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final controller = CalculationsController(storage: storage);
    await controller.loadSampleEstimates(now: DateTime(2026, 4, 20));

    final original = controller.findById('sample_main_roof')!;
    final updated = original.copyWith(label: 'Updated main roof');
    await controller.updateCalculation(updated);

    final reloaded = CalculationsController(storage: storage);
    await reloaded.load();
    final saved = reloaded.findById('sample_main_roof')!;
    expect(saved.label, 'Updated main roof');
    expect(saved.isFavorite, isTrue);
    expect(saved.reminders.length, original.reminders.length);
    expect(
      saved.completedMilestoneIds,
      original.completedMilestoneIds,
    );
  });

  testWidgets('HistoryScreen supports editing and deleting via row menu',
      (tester) async {
    final controller = CalculationsController();
    addTearDown(controller.dispose);
    await controller.loadSampleEstimates(now: DateTime(2026, 4, 20));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HistoryScreen(calculationsController: controller),
      ),
    );

    // Edit first entry ("Main house roof")
    await tester.tap(find.byTooltip('More options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit estimate'));
    await tester.pumpAndSettle();

    expect(find.text('Edit estimate'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Estimate name'),
      'Renovated main roof',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Roof area (m²)'),
      '150',
    );

    final updateButton = find.text('Update estimate');
    await tester.scrollUntilVisible(
      updateButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(updateButton);
    await tester.pumpAndSettle();
    await tester.tap(updateButton);
    await tester.pumpAndSettle();

    expect(find.text('Renovated main roof'), findsOneWidget);
    final edited = controller.findById('sample_main_roof')!;
    expect(edited.roofAreaSqMeters, closeTo(150, 0.01));
    expect(edited.isFavorite, isTrue);

    // Delete via row menu and undo
    await tester.tap(find.byTooltip('More options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete estimate'));
    await tester.pumpAndSettle();

    expect(find.text('3 estimates'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('4 estimates'), findsOneWidget);
  });
}
