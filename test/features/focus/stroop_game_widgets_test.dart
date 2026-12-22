import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/widgets/stroop_game_widgets.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  group('StroopScoreHeader', () {
    testWidgets('shows score and streak and forwards back action', (
      tester,
    ) async {
      var backPressed = false;

      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: StroopScoreHeader(
                score: 42,
                streak: 3,
                primaryTextColor: Colors.black,
                mutedTextColor: Colors.black54,
                backTooltip: 'Back',
                onBack: () => backPressed = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('SCORE'), findsOneWidget);
      expect(find.text('42'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      expect(backPressed, isTrue);
    });
  });

  group('StroopRoundTimer', () {
    testWidgets('reflects the current remaining fraction', (tester) async {
      final remaining = ValueNotifier<double>(0.4);
      addTearDown(remaining.dispose);

      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: StroopRoundTimer(
                valueListenable: remaining,
                trackColor: Colors.black12,
                colorForRemaining: (value) =>
                    value > 0.5 ? Colors.green : Colors.red,
              ),
            ),
          ),
        ),
      );

      var progress = tester.widget<FractionallySizedBox>(
        find.byType(FractionallySizedBox),
      );
      expect(progress.widthFactor, 0.4);

      remaining.value = 0.8;
      await tester.pump();
      progress = tester.widget<FractionallySizedBox>(
        find.byType(FractionallySizedBox),
      );
      expect(progress.widthFactor, 0.8);
    });
  });

  group('StroopPrompt and StroopWordDisplay', () {
    testWidgets('shows the prompt and the word with the supplied ink color', (
      tester,
    ) async {
      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Column(
                children: [
                  StroopPrompt(
                    text: 'What color do you see?',
                    animationKey: 'prompt-1',
                    textColor: Colors.black,
                  ),
                  StroopWordDisplay(
                    word: 'GREEN',
                    animationKey: 'word-1',
                    inkColor: Colors.purple,
                    isLightTheme: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('What color do you see?'), findsOneWidget);
      final word = tester.widget<Text>(find.text('GREEN'));
      expect(word.textDirection, TextDirection.ltr);
      expect(word.style?.color, Colors.purple);
      expect(word.style?.fontSize, 60);
    });
  });

  group('StroopAnswerGrid', () {
    testWidgets(
      'renders the labels and reports the label index, not bg index',
      (tester) async {
        int? selectedColor;
        const buttonOrder = [0, 1, 2, 3, 4, 5];
        const backgroundOrder = [1, 0, 3, 2, 5, 4];

        await tester.pumpWidget(
          withScreenUtil(
            (_) => MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 340,
                    child: StroopAnswerGrid(
                      colors: defaultStroopColors,
                      buttonOrder: buttonOrder,
                      buttonBackgroundOrder: backgroundOrder,
                      isLightTheme: true,
                      enabled: true,
                      onColorSelected: (index) => selectedColor = index,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        for (final color in defaultStroopColors) {
          expect(find.text(color.label), findsOneWidget);
        }

        await tester.tap(find.text('RED'));
        expect(selectedColor, 0);
      },
    );

    testWidgets('does not forward taps when answers are disabled', (
      tester,
    ) async {
      var tapCount = 0;

      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 340,
                  child: StroopAnswerGrid(
                    colors: defaultStroopColors,
                    buttonOrder: const [0, 1, 2, 3, 4, 5],
                    buttonBackgroundOrder: const [1, 0, 3, 2, 5, 4],
                    isLightTheme: false,
                    enabled: false,
                    onColorSelected: (_) => tapCount++,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('RED'));
      expect(tapCount, 0);
    });
  });

  testWidgets('StroopProgressLabel keeps progress left-to-right', (
    tester,
  ) async {
    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: StroopProgressLabel(
              text: 'Round 2 · 3 / 15',
              textColor: Colors.grey,
            ),
          ),
        ),
      ),
    );

    final progress = tester.widget<Text>(find.text('Round 2 · 3 / 15'));
    expect(progress.textDirection, TextDirection.ltr);
  });
}
