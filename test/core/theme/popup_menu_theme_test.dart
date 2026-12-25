import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/widgets/schulte_game_widgets.dart';
import 'package:life_game/features/plan/presentation/widgets/goal_header.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  testWidgets('AppTheme defines popupMenuTheme for light and dark palettes',
      (tester) async {
    await tester.pumpWidget(
      withScreenUtil(
        (_) {
          for (final entry in [
            (theme: AppTheme.light, palette: AppColors.light),
            (theme: AppTheme.dark, palette: AppColors.dark),
          ]) {
            final menuTheme = entry.theme.popupMenuTheme;
            expect(menuTheme.color, entry.palette.cardBackground);
            expect(menuTheme.surfaceTintColor, Colors.transparent);
            expect(menuTheme.position, PopupMenuPosition.under);
            expect(menuTheme.elevation, 6);
            final shape = menuTheme.shape as RoundedRectangleBorder;
            expect(shape.side.color, entry.palette.cardBorder);
          }
          return const SizedBox.shrink();
        },
      ),
    );
  });

  testWidgets('GoalHeader menu uses Goal options tooltip and triggers callbacks',
      (tester) async {
    var edited = false;
    var deleted = false;
    final strings = AppStrings.instance;

    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(
              body: GoalHeader(
                title: 'Sample Goal',
                onBack: () {},
                onEdit: () => edited = true,
                onDelete: () => deleted = true,
              ),
            ),
          ),
        ),
      ),
    );

    final menuButton = find.byTooltip(strings.planGoalOptions);
    expect(menuButton, findsOneWidget);

    await tester.tap(menuButton);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(strings.planEditGoal), findsOneWidget);
    expect(find.text(strings.planDeleteGoal), findsOneWidget);

    await tester.tap(find.text(strings.planEditGoal));
    await tester.pumpAndSettle();
    expect(edited, isTrue);

    await tester.tap(menuButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.planDeleteGoal));
    await tester.pumpAndSettle();
    expect(deleted, isTrue);
  });

  testWidgets('SchulteGameAppBar popup menu keeps grid selection callback',
      (tester) async {
    int? selected;

    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            appBar: SchulteGameAppBar(
              title: const Text('Schulte'),
              gridSize: 5,
              backgroundColor: AppColors.dark.background,
              menuColor: AppColors.dark.cardBackground,
              timerColor: AppColors.dark.onSurface,
              outlineColor: AppColors.dark.outline,
              onBack: () {},
              onGridSizeSelected: (value) => selected = value,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('5×5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('6×6  (1–36)'));
    await tester.pumpAndSettle();
    expect(selected, 6);
  });
}
