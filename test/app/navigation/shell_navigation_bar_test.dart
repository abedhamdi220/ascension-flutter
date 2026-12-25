import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/app/navigation/widgets/shell_navigation_bar.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  testWidgets('shows all destinations and reports the tapped destination', (
    tester,
  ) async {
    int? selectedIndex;

    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.dark,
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

  testWidgets('shrink-wraps to the bottom instead of consuming page height', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final bodyKey = GlobalKey();

    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: SizedBox.expand(key: bodyKey),
            bottomNavigationBar: ShellNavigationBar(
              selectedIndex: 0,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.takeException(),
      isNull,
      reason: 'The navigation bar must not report layout overflows.',
    );

    final navigationCanvas = find.byWidgetPredicate(
      (widget) =>
          widget is ColoredBox && widget.color == AppColors.dark.background,
    );
    final navigationHeight = tester.getSize(navigationCanvas).height;
    final bodyHeight = tester.getSize(find.byKey(bodyKey)).height;

    // The bar should occupy only its content height plus safe-area insets.
    // A Center that expands to Scaffold's maxHeight would fail both checks.
    expect(navigationHeight, lessThan(140));
    expect(bodyHeight, greaterThan(600));
  });

  testWidgets('does not overflow on compact screens with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      withScreenUtil(
        (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(1.5)),
          child: MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: const SizedBox.expand(),
              bottomNavigationBar: ShellNavigationBar(
                selectedIndex: 0,
                onDestinationSelected: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.takeException(),
      isNull,
      reason: 'Navigation labels must fit with enlarged system text.',
    );
  });

  testWidgets('uses the shared theme surfaces in dark and light modes', (
    tester,
  ) async {
    Widget buildNavigation(ThemeData theme) {
      return withScreenUtil(
        (_) => MaterialApp(
          theme: theme,
          home: Scaffold(
            bottomNavigationBar: ShellNavigationBar(
              selectedIndex: 2,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(buildNavigation(AppTheme.dark));
    await tester.pumpAndSettle();

    expect(find.byType(SafeArea), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox && widget.color == AppColors.dark.background,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Material &&
            widget.color == AppColors.dark.surface &&
            widget.shape is RoundedRectangleBorder,
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(buildNavigation(AppTheme.light));
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox && widget.color == AppColors.light.background,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Material &&
            widget.color == AppColors.light.surface &&
            widget.shape is RoundedRectangleBorder,
      ),
      findsOneWidget,
    );
  });

  testWidgets('allows no destination to be selected on a subroute', (
    tester,
  ) async {
    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.dark,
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
