import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/models/harvest_calculation.dart';
import 'package:rainwater_calculator/providers/calculations_controller.dart';
import 'package:rainwater_calculator/screens/history_screen.dart';
import 'package:rainwater_calculator/services/local_storage_service.dart';
import 'package:rainwater_calculator/theme/app_theme.dart';

void main() {
  test('Directory supports search, roof filter, sorting, and restore',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final controller =
        CalculationsController(storage: LocalStorageService(prefs));
    await controller.loadSampleEstimates(now: DateTime(2026, 4, 20));

    // Name A-Z sort
    controller.setSortOption(CalculationSortOption.nameAsc);
    expect(
      controller.directoryCalculations.first.label,
      'Back patio clay tile',
    );
    expect(
      controller.directoryCalculations.last.label,
      'Terrace & garage slab',
    );

    // Highest yield sort
    controller.setSortOption(CalculationSortOption.highestYield);
    expect(controller.directoryCalculations.first.label, 'Main house roof');

    // Oldest first sort
    controller.setSortOption(CalculationSortOption.oldest);
    expect(controller.directoryCalculations.first.label, 'Garden shed shingle');

    // Search + category filter isolated from Dashboard filter
    controller.setSearchQuery('terrace');
    expect(controller.directoryCalculations.length, 1);
    expect(controller.selectedRoofFilter, isNull);

    controller.setSearchQuery('');
    controller.setDirectoryRoofFilter(RoofType.concrete);
    expect(controller.directoryCalculations.single.roofType, RoofType.concrete);
    expect(controller.selectedRoofFilter, isNull);

    // Remove and restore persists cleanly
    final removed = await controller.removeById('sample_garage');
    expect(removed, isNotNull);
    expect(controller.calculations.length, 3);
    await controller.restore(removed!);
    expect(controller.calculations.length, 4);
  });

  testWidgets('HistoryScreen searches, filters, sorts, and undoes delete',
      (tester) async {
    final controller = CalculationsController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HistoryScreen(calculationsController: controller),
      ),
    );

    expect(find.text('No saved calculations'), findsOneWidget);
    await tester.tap(find.text('Load sample estimates'));
    await tester.pumpAndSettle();

    expect(find.text('4 estimates'), findsOneWidget);

    // Search narrows down list
    await tester.enterText(find.byType(TextField), 'garden');
    await tester.pumpAndSettle();
    expect(find.text('1 estimate'), findsOneWidget);
    expect(find.text('Garden shed shingle'), findsOneWidget);

    // Clear search button restores all 4
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('4 estimates'), findsOneWidget);

    // Category filter chip
    final clayChip = find.widgetWithText(FilterChip, 'Clay / Tile');
    await tester.ensureVisible(clayChip);
    await tester.pumpAndSettle();
    await tester.tap(clayChip);
    await tester.pumpAndSettle();
    expect(find.text('1 estimate'), findsOneWidget);
    expect(find.text('Back patio clay tile'), findsOneWidget);

    // Sort menu switches sort label
    await tester.tap(find.text('Newest first'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Name A–Z'));
    await tester.pumpAndSettle();
    expect(controller.sortOption, CalculationSortOption.nameAsc);

    // Reset back to All and delete + Undo via detail sheet
    final chipScrollable = find.descendant(
      of: find.byType(ListView).first,
      matching: find.byType(Scrollable),
    );
    final allChip = find.widgetWithText(FilterChip, 'All');
    await tester.scrollUntilVisible(
      allChip,
      -200,
      scrollable: chipScrollable,
    );
    await tester.ensureVisible(allChip);
    await tester.pumpAndSettle();
    await tester.tap(allChip);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back patio clay tile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete estimate'));
    await tester.pumpAndSettle();

    expect(find.text('3 estimates'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('4 estimates'), findsOneWidget);
  });
}
