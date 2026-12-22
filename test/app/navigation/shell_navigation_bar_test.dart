import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/app/navigation/widgets/shell_navigation_bar.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  testWidgets('shows all destinations and reports the tapped destination', (
    tester,
  ) async {
    int? selectedIndex;

    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          home: Scaffold(
            bottomNavigationBar: ShellNavigationBar(
              selectedIndex: 0,
              onDestinationSelected: (index) => selectedIndex = index,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Foundation'), findsOneWidget);
    expect(find.text('Profession'), findsOneWidget);
    expect(find.text('Business'), findsOneWidget);
    expect(find.text('Plan'), findsOneWidget);

    await tester.tap(find.text('Foundation'));
    expect(selectedIndex, 1);
  });

  testWidgets('allows no destination to be selected on a subroute', (
    tester,
  ) async {
    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          home: Scaffold(
            bottomNavigationBar: ShellNavigationBar(
              selectedIndex: null,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in [
      'Home',
      'Foundation',
      'Profession',
      'Business',
      'Plan',
    ]) {
      final semanticsFinder = find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == label,
        description: 'Semantics widget for $label',
      );
      expect(semanticsFinder, findsOneWidget);

      final semanticsWidget = tester.widget<Semantics>(semanticsFinder);
      expect(semanticsWidget.properties.selected, isFalse);
    }
  });
}
