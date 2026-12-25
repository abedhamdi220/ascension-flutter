import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/features/skills/presentation/widgets/skill_page_actions.dart';
import 'package:life_game/features/skills/presentation/widgets/skill_page_progress_widgets.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  Future<void> verifySharedSkillControlsFollowTheme(
    WidgetTester tester, {
    required ThemeData Function() themeBuilder,
    required AppPalette palette,
  }) async {
    var activityTapCount = 0;
    var startTapCount = 0;

    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: themeBuilder(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    FoundationTimerPanel(
                      level: 2,
                      currentLevelXp: 25,
                      nextLevelXp: 100,
                      remainderSeconds: 45,
                      starting: false,
                      onStart: () => startTapCount++,
                    ),
                    const SizedBox(height: 12),
                    SkillActivityPill(
                      label: 'Presentation practice',
                      selected: true,
                      enabled: true,
                      onTap: () => activityTapCount++,
                    ),
                    const SizedBox(height: 12),
                    SkillStartButton(
                      label: AppStrings.instance.skillStartSession,
                      loading: false,
                      onPressed: () => startTapCount++,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final timerTitle = find.text('Lv 2 · 25 / 100 Skill XP');
    expect(timerTitle, findsOneWidget);
    final timerCardFinder = find
        .ancestor(of: timerTitle, matching: find.byType(Container))
        .first;
    final timerCard = tester.widget<Container>(timerCardFinder);
    final timerDecoration = timerCard.decoration! as BoxDecoration;
    expect(timerDecoration.color, palette.cardBackground);
    expect((timerDecoration.border! as Border).top.color, palette.cardBorder);

    final timerRing = tester.widget<LevelRing>(find.byType(LevelRing));
    expect(timerRing.color, palette.gold);
    expect(timerRing.trackColor, palette.track);
    expect(timerRing.innerColor, palette.surface);
    expect(timerRing.borderColor, palette.outline);

    final activityInkFinder = find.descendant(
      of: find.byType(SkillActivityPill),
      matching: find.byType(Ink),
    );
    final activityInk = tester.widget<Ink>(activityInkFinder);
    final activityDecoration = activityInk.decoration! as BoxDecoration;
    expect(activityDecoration.color, palette.chipSelectedBackground);
    expect(
      (activityDecoration.border! as Border).top.color,
      palette.chipSelectedBorder,
    );

    final activityText = tester.widget<Text>(
      find.descendant(
        of: find.byType(SkillActivityPill),
        matching: find.text('Presentation practice'),
      ),
    );
    expect(activityText.style?.color, palette.chipSelectedText);

    final startButtonFinder = find.byType(FilledButton);
    expect(startButtonFinder, findsNWidgets(2));
    final buttonContext = tester.element(startButtonFinder.last);
    expect(
      Theme.of(buttonContext).filledButtonTheme.style?.backgroundColor
          ?.resolve(const <WidgetState>{}),
      palette.gold,
    );

    await tester.tap(find.byType(SkillActivityPill));
    await tester.pump();
    expect(activityTapCount, 1);

    await tester.ensureVisible(startButtonFinder.last);
    await tester.tap(startButtonFinder.last);
    await tester.pump();
    expect(startTapCount, 1);
  }

  testWidgets('skill timer and profession controls follow light theme', (
    tester,
  ) async {
    await verifySharedSkillControlsFollowTheme(
      tester,
      themeBuilder: () => AppTheme.light,
      palette: AppColors.light,
    );
  });

  testWidgets('skill timer and profession controls follow dark theme', (
    tester,
  ) async {
    await verifySharedSkillControlsFollowTheme(
      tester,
      themeBuilder: () => AppTheme.dark,
      palette: AppColors.dark,
    );
  });
}
