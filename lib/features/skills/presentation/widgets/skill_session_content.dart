import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/theme/app_font_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_progress_bar.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/features/skills/presentation/theme/skills_sizes.dart';
import 'package:life_game/features/skills/presentation/widgets/skill_session_widgets.dart';
import 'package:material_ui/material_ui.dart';

class SkillSessionContent extends StatelessWidget {
  const SkillSessionContent({
    required this.skillXp,
    required this.level,
    required this.currentLevelXp,
    required this.xpForNextLevel,
    required this.remainderSeconds,
    required this.elapsedSecondsListenable,
    required this.characterXpBuilder,
    required this.formatTime,
    required this.isPaused,
    required this.ending,
    required this.eyeBreakEveryMinutes,
    required this.onTogglePause,
    required this.onEndSession,
    super.key,
  });

  final int skillXp;
  final int level;
  final int currentLevelXp;
  final int xpForNextLevel;
  final int remainderSeconds;
  final ValueListenable<int> elapsedSecondsListenable;
  final int Function(int elapsedSeconds) characterXpBuilder;
  final String Function(int seconds) formatTime;
  final bool isPaused;
  final bool ending;
  final int eyeBreakEveryMinutes;
  final VoidCallback onTogglePause;
  final VoidCallback onEndSession;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final palette = context.palette;
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, viewportConstraints) {
          final availableRingWidth =
              (viewportConstraints.maxWidth - AppSizes.s32).clamp(120.0, 480.0);
          final availableRingHeight = (viewportConstraints.maxHeight * 0.36)
              .clamp(120.0, 320.0);
          final ringSize = math
              .min(
                SkillsSizes.sessionRingSize,
                math.min(availableRingWidth, availableRingHeight),
              )
              .toDouble();

          final isNarrow = viewportConstraints.maxWidth < 360;
          final pauseButton = OutlinedButton(
            onPressed: ending ? null : onTogglePause,
            child: Text(
              isPaused ? strings.sessionResume : strings.sessionPause,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          );
          final endButton = SkillSessionEndButton(
            label: strings.sessionEnd,
            enabled: !ending,
            onTap: onEndSession,
          );

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AppSizes.s16,
                    AppSizes.s12,
                    AppSizes.s16,
                    AppSizes.s16,
                  ),
                  child: AppContentWidth(
                    maxWidth: 480,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Current skill level and XP remain live from the controller.
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(AppSizes.s12),
                          decoration: BoxDecoration(
                            color: palette.cardBackground,
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusCard,
                            ),
                            border: Border.all(color: palette.cardBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Lv $level · $currentLevelXp / $xpForNextLevel Skill XP',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      fontFamily: AppFontFamilies.body,
                                      fontSize: AppSizes.font(
                                        10,
                                        min: 10,
                                        max: 10,
                                      ),
                                      color: palette.muted,
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                              AppSizes.gapH8,
                              AppProgressBar(
                                value: SkillCurve.progressFor(skillXp),
                                height: 5,
                              ),
                            ],
                          ),
                        ),
                        AppSizes.gapH12,
                        ValueListenableBuilder<int>(
                          valueListenable: elapsedSecondsListenable,
                          builder: (context, elapsedSeconds, child) {
                            final combinedSeconds =
                                remainderSeconds + elapsedSeconds;
                            final remainder =
                                combinedSeconds % EconomyConfig.secondsPerPoint;
                            final nextPointSeconds = remainder == 0
                                ? EconomyConfig.secondsPerPoint
                                : EconomyConfig.secondsPerPoint - remainder;
                            final progress =
                                remainder / EconomyConfig.secondsPerPoint;
                            final earnedBlocks =
                                combinedSeconds ~/
                                EconomyConfig.secondsPerPoint;
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  height: ringSize,
                                  child: Center(
                                    child: LevelRing(
                                      value: progress,
                                      size: ringSize,
                                      strokeWidth: math.min(
                                        AppSizes.ringStroke,
                                        ringSize / 2,
                                      ),
                                      showGlow: false,
                                      color: palette.gold,
                                      trackColor: palette.track,
                                      innerColor: palette.surface,
                                      innerInset: AppSizes.s20,
                                      borderColor: palette.outline,
                                      borderWidth: AppSizes.scale(1),
                                      child: Padding(
                                        padding: EdgeInsets.all(AppSizes.s8),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                formatTime(elapsedSeconds),
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelMedium
                                                    ?.copyWith(
                                                      fontFamily:
                                                          AppFontFamilies.body,
                                                      fontSize: AppFontSizes
                                                          .sessionTimer,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: palette.onSurface,
                                                      fontFeatures: const [
                                                        FontFeature.tabularFigures(),
                                                      ],
                                                    ),
                                              ),
                                              AppSizes.gapH4,
                                              Text(
                                                '${strings.sessionNextPoint} ${formatTime(nextPointSeconds)}',
                                                textAlign: TextAlign.center,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelMedium
                                                    ?.copyWith(
                                                      fontFamily:
                                                          AppFontFamilies.body,
                                                      fontSize: AppSizes.font(
                                                        10,
                                                        min: 10,
                                                        max: 10,
                                                      ),
                                                      color: palette.muted,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                AppSizes.gapH12,
                                Row(
                                  children: [
                                    Expanded(
                                      child: SkillSessionMetricCard(
                                        label: strings.skillXp,
                                        value: '+$earnedBlocks',
                                      ),
                                    ),
                                    AppSizes.gapW8,
                                    Expanded(
                                      child: SkillSessionMetricCard(
                                        label: 'Character XP',
                                        value:
                                            '+${characterXpBuilder(elapsedSeconds)}',
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                        AppSizes.gapH12,
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSizes.s8,
                            vertical: AppSizes.s4,
                          ),
                          child: Text(
                            'Every 10 minutes of active practice = 1 point · Eye break every $eyeBreakEveryMinutes min',
                            textAlign: TextAlign.center,
                            softWrap: true,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  fontFamily: AppFontFamilies.body,
                                  fontSize: AppSizes.font(10, min: 10, max: 10),
                                  color: palette.muted,
                                  height: 1.4,
                                ),
                          ),
                        ),
                        AppSizes.gapH12,
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  AppSizes.s16,
                  AppSizes.s8,
                  AppSizes.s16,
                  AppSizes.s12,
                ),
                child: AppContentWidth(
                  maxWidth: 480,
                  child: isNarrow
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [pauseButton, AppSizes.gapH8, endButton],
                        )
                      : Row(
                          children: [
                            Expanded(child: pauseButton),
                            AppSizes.gapW8,
                            Expanded(child: endButton),
                          ],
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
