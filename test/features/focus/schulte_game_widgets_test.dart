import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/widgets/schulte_game_widgets.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  group('SchulteGameAppBar', () {
    testWidgets('shows the supplied timer and selected grid size', (
      tester,
    ) async {
      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              appBar: SchulteGameAppBar(
                title: const Text('12.3'),
                gridSize: 5,
                backgroundColor: Colors.white,
                menuColor: Colors.white,
                timerColor: Colors.black,
                outlineColor: Colors.black26,
                onBack: () {},
                onGridSizeSelected: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('12.3'), findsOneWidget);
      expect(find.text('5×5'), findsOneWidget);
    });

    testWidgets('forwards the selected grid size', (tester) async {
      int? selectedSize;

      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              appBar: SchulteGameAppBar(
                title: const Text('0.0'),
                gridSize: 5,
                backgroundColor: Colors.white,
                menuColor: Colors.white,
                timerColor: Colors.black,
                outlineColor: Colors.black26,
                onBack: () {},
                onGridSizeSelected: (size) => selectedSize = size,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('5×5'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('6×6  (1–36)'));
      await tester.pumpAndSettle();

      expect(selectedSize, 6);
    });
  });

  group('SchulteBoard', () {
    testWidgets('renders every supplied number and forwards a cell tap', (
      tester,
    ) async {
      int? selectedNumber;

      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Center(
                child: SchulteBoard(
                  gridSize: 2,
                  numbers: const [1, 2, 3, 4],
                  size: 240,
                  cellBackgroundColor: Colors.white,
                  borderColor: Colors.black,
                  numberColor: Colors.black,
                  enabled: true,
                  onNumberSelected: (number) => selectedNumber = number,
                ),
              ),
            ),
          ),
        ),
      );

      for (var number = 1; number <= 4; number++) {
        expect(find.text('$number'), findsOneWidget);
      }

      await tester.tap(find.text('3'));
      expect(selectedNumber, 3);
    });

    testWidgets('does not forward taps when the board is disabled', (
      tester,
    ) async {
      var tapCount = 0;

      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Center(
                child: SchulteBoard(
                  gridSize: 2,
                  numbers: const [1, 2, 3, 4],
                  size: 240,
                  cellBackgroundColor: Colors.white,
                  borderColor: Colors.black,
                  numberColor: Colors.black,
                  enabled: false,
                  onNumberSelected: (_) => tapCount++,
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('1'));
      expect(tapCount, 0);
    });
  });
}
