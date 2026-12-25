import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/features/skills/presentation/widgets/skill_session_content.dart';
import 'package:life_game/features/skills/presentation/widgets/skill_session_widgets.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  Future<void> pumpSession(
    WidgetTester tester, {
    required ThemeData Function() themeBuilder,
    required ValueNotifier<int> elapsedSeconds,
    required VoidCallback onPause,
    required VoidCallback onEnd,
  }) async {
    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: themeBuilder(),
          home: Scaffold(
            body: SkillSessionContent(
              skillXp: 25,
              level: 2,
              currentLevelXp: 25,
              xpForNextLevel: 100,
              remainderSeconds: 30,
              elapsedSecondsListenable: elapsedSeconds,
              characterXpBuilder: (_) => 12,
              formatTime: (seconds) {
                final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
                final remaining = (seconds % 60).toString().padLeft(2, '0');
                return '$minutes:$remaining';
              },
              isPaused: false,
              ending: false,
              eyeBreakEveryMinutes: 15,
              onTogglePause: onPause,
              onEndSession: onEnd,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> verifyTheme(
    WidgetTester tester, {
    required ThemeData Function() themeBuilder,
    required AppPalette palette,
  }) async {
    final elapsedSeconds = ValueNotifier<int>(40);
    addTearDown(elapsedSeconds.dispose);

    var pauseCalls = 0;
    var endCalls = 0;

    await pumpSession(
      tester,
      themeBuilder: themeBuilder,
      elapsedSeconds: elapsedSeconds,
      onPause: () => pauseCalls++,
      onEnd: () => endCalls++,
    );

    final levelText = find.text('Lv 2 · 25 / 100 Skill XP');
    final levelCardFinder = find
        .ancestor(of: levelText, matching: find.byType(Container))
        .first;
    final levelCard = tester.widget<Container>(levelCardFinder);
    expect(
      (levelCard.decoration! as BoxDecoration).color,
      palette.cardBackground,
    );
    expect(
      ((levelCard.decoration! as BoxDecoration).border! as Border).top.color,
      palette.cardBorder,
    );

    final ring = tester.widget<LevelRing>(find.byType(LevelRing));
    expect(ring.color, palette.gold);
    expect(ring.trackColor, palette.track);
    expect(ring.innerColor, palette.surface);
    expect(ring.borderColor, palette.outline);
    expect(find.text('00:40'), findsOneWidget);
    expect(find.text('+0'), findsOneWidget);

    final metricCardFinder = find.byType(SkillSessionMetricCard).first;
    final metricContainerFinder = find.descendant(
      of: metricCardFinder,
      matching: find.byType(Container),
    );
    final metricCard = tester.widget<Container>(metricContainerFinder);
    expect(
      (metricCard.decoration! as BoxDecoration).color,
      palette.cardBackground,
    );
    expect(
      ((metricCard.decoration! as BoxDecoration).border! as Border).top.color,
      palette.cardBorder,
    );

    elapsedSeconds.value = 600;
    await tester.pump();
    expect(find.text('10:00'), findsOneWidget);
    expect(find.text('+1'), findsOneWidget);

    final context = tester.element(find.byType(FilledButton));
    final buttonTheme = Theme.of(context);
    expect(
      buttonTheme.filledButtonTheme.style?.backgroundColor?.resolve(
        const <WidgetState>{},
      ),
      palette.gold,
    );
    expect(
      buttonTheme.outlinedButtonTheme.style?.foregroundColor?.resolve(
        const <WidgetState>{},
      ),
      palette.primary,
    );

    expect(find.byType(OutlinedButton), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);

    await tester.tap(find.byType(OutlinedButton));
    await tester.pump();
    expect(pauseCalls, 1);
    expect(endCalls, 0);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(pauseCalls, 1);
    expect(endCalls, 1);
  }

  testWidgets('session UI follows the centralized light palette', (
    tester,
  ) async {
    await verifyTheme(
      tester,
      themeBuilder: () => AppTheme.light,
      palette: AppColors.light,
    );
  });

  testWidgets('session UI follows the centralized dark palette', (
    tester,
  ) async {
    await verifyTheme(
      tester,
      themeBuilder: () => AppTheme.dark,
      palette: AppColors.dark,
    );
  });
}
