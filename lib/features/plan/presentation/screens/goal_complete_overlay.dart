import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/services/overlay_queue.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/features/plan/presentation/controllers/plan_controller.dart';
import 'package:life_game/features/plan/presentation/widgets/plan_editorial_banner.dart';

abstract final class GoalCompleteOverlay {
  static Future<void> show(
    BuildContext context,
    GoalCompletionEvent event,
  ) async {
    final queue = context.read<OverlayQueue>();
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    var routeActive = false;

    await queue.enqueue<Object?>(
      () async {
        if (!context.mounted) return null;
        routeActive = true;
        await showGeneralDialog<void>(
          context: context,
          useRootNavigator: true,
          barrierDismissible: false,
          barrierLabel: 'Goal completed',
          barrierColor: AppColors.black.withValues(alpha: 0.85),
          transitionDuration: const Duration(milliseconds: 220),
          pageBuilder: (dialogContext, animation, secondaryAnimation) =>
              _GoalCompletePage(
                event: event,
                onContinue: () {
                  if (!routeActive) return;
                  routeActive = false;
                  Navigator.of(dialogContext, rootNavigator: true).pop();
                },
              ),
          transitionBuilder: (context, animation, secondaryAnimation, child) =>
              FadeTransition(opacity: animation, child: child),
        );
        routeActive = false;
        return null;
      },
      onPriorityRequest: () {
        // Eye Break must be able to pre-empt a Goal Complete overlay as well as
        // Level Up. The explicit routeActive guard prevents popping its parent
        // route if Continue has already closed this overlay.
        if (!routeActive || !rootNavigator.mounted || !rootNavigator.canPop()) {
          return false;
        }
        routeActive = false;
        rootNavigator.pop();
        return true;
      },
    );
  }
}

class _GoalCompletePage extends StatelessWidget {
  const _GoalCompletePage({required this.event, required this.onContinue});

  final GoalCompletionEvent event;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // V11.4 Editorial Palette Tokens
    final baseBg = isDark
        ? AppColors.colorFF101114
        : AppColors.lightPageBackgroundStart;
    final cardBg = context.palette.cardBackground;
    final cardBorder = context.palette.cardBorder;
    final primaryText = isDark
        ? AppColors.colorFFF0E8DA
        : AppColors.focusSchulteStatLightForeground;
    final mutedText = isDark
        ? AppColors.focusMutedDark
        : AppColors.focusMutedLight;
    final goldAccent = isDark
        ? AppColors.onboardingLightCycleSelectedBorder
        : AppColors.focusSchulteStatLightAccent;
    final ringTrack = isDark
        ? AppColors.colorFF39332A
        : AppColors.colorFFDED3C0;
    final ringInner = isDark
        ? AppColors.colorFF18191C
        : AppColors.skillDetailHistoryLight;
    final chipOnBg = context.palette.chipSelectedBackground;
    final chipOnBorder = context.palette.chipSelectedBorder;
    final chipOnText = context.palette.chipSelectedText;

    return PopScope<void>(
      canPop: false,
      child: Scaffold(
        backgroundColor: baseBg,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, viewport) {
              final contentMinHeight =
                  (viewport.maxHeight -
                          AppSizes.buttonHeight -
                          AppSizes.s24 -
                          AppSizes.s24)
                      .clamp(0.0, double.infinity)
                      .toDouble();

              return Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        AppSizes.s16,
                        AppSizes.s12,
                        AppSizes.s16,
                        AppSizes.s12,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: contentMinHeight,
                        ),
                        child: AppContentWidth(
                          maxWidth: 440,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const PlanEditorialBanner(
                                eyebrow: 'MILESTONE ACHIEVED',
                                title: 'You reached the summit',
                                supportingLine:
                                    'Consistency turns goals into achievements',
                              ),
                              AppSizes.gapH24,
                              // V11.4 '.lu' rays + trophy ring
                              Stack(
                                alignment: Alignment.center,
                                clipBehavior: Clip.none,
                                children: [
                                  Positioned(
                                    top: -52,
                                    child: IgnorePointer(
                                      child: CustomPaint(
                                        size: const Size(300, 300),
                                        painter: _AchievementRaysPainter(
                                          color: AppColors
                                              .skillTreeRingDarkColor
                                              .withValues(
                                                alpha: isDark ? 0.19 : 0.22,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  LevelRing(
                                    value: 1,
                                    size: AppSizes.scale(150),
                                    strokeWidth: AppSizes.scale(14),
                                    color: goldAccent,
                                    trackColor: ringTrack,
                                    innerColor: ringInner,
                                    showGlow: false,
                                    child: AppSvgIcon(
                                      AppAssets.iconTrophy,
                                      size: AppSizes.scale(56),
                                      color: goldAccent,
                                    ),
                                  ),
                                ],
                              ),
                              AppSizes.gapH16,
                              if (event.badgeUnlockedNow) ...[
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: AppSizes.scale(14),
                                    vertical: AppSizes.scale(5),
                                  ),
                                  decoration: BoxDecoration(
                                    color: chipOnBg,
                                    borderRadius: BorderRadius.circular(
                                      AppSizes.radiusPill,
                                    ),
                                    border: Border.all(color: chipOnBorder),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AppSvgIcon(
                                        AppAssets.iconTrophy,
                                        size: AppSizes.iconS,
                                        color: chipOnText,
                                      ),
                                      SizedBox(width: AppSizes.s6),
                                      Text(
                                        strings.planAchievementBadge,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color: chipOnText,
                                              fontSize: AppSizes.font(
                                                11,
                                                min: 10,
                                                max: 12,
                                              ),
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.6,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                AppSizes.gapH10,
                              ],
                              Text(
                                event.goal.name,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontFamily: AppFontFamilies.brand,
                                      fontWeight: FontWeight.w700,
                                      fontSize: AppSizes.font(
                                        26,
                                        min: 22,
                                        max: 30,
                                      ),
                                      color: primaryText,
                                    ),
                              ),
                              AppSizes.gapH6,
                              Text(
                                '${strings.planGoalLevelShort(event.progress.level)} · ${strings.planTaskCount(event.progress.completedTasks, event.progress.totalTasks)}',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: mutedText),
                              ),
                              AppSizes.gapH16,
                              AppCard(
                                flat: true,
                                backgroundColor: cardBg,
                                borderColor: cardBorder,
                                radius: AppSizes.scale(16),
                                padding: EdgeInsets.symmetric(
                                  horizontal: AppSizes.s16,
                                  vertical: AppSizes.s14,
                                ),
                                child: Text(
                                  !event.badgePersisted
                                      ? strings.planGoalMasterPending
                                      : event.badgeUnlockedNow
                                      ? strings.planGoalMasterUnlocked
                                      : strings.planGoalAlreadyBadged,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(color: mutedText),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSizes.s16,
                      AppSizes.s8,
                      AppSizes.s16,
                      AppSizes.s16,
                    ),
                    child: AppContentWidth(
                      maxWidth: 440,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: onContinue,
                          borderRadius: BorderRadius.circular(
                            AppSizes.scale(14),
                          ),
                          child: Ink(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              vertical: AppSizes.scale(14),
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                AppSizes.scale(14),
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark
                                    ? const [
                                        AppColors.skillDetailActionDarkStart,
                                        AppColors.skillDetailActionDarkEnd,
                                      ]
                                    : const [
                                        AppColors.colorFFE2C27D,
                                        AppColors.colorFFB98741,
                                      ],
                              ),
                              border: Border.all(
                                color: isDark
                                    ? AppColors.skillDetailActionDarkBorder
                                          .withValues(alpha: 0.55)
                                    : AppColors.colorFFC39B5C,
                              ),
                            ),
                            child: Text(
                              strings.continueLabel,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: AppColors.skillDetailActionDarkText,
                                    fontSize: AppSizes.font(
                                      15,
                                      min: 14,
                                      max: 16,
                                    ),
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.3,
                                  ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AchievementRaysPainter extends CustomPainter {
  const _AchievementRaysPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.44);
    final radius = size.width * 0.5;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final shader = RadialGradient(
      center: Alignment.center,
      radius: 0.95,
      colors: [
        color,
        color.withValues(alpha: color.a * 0.55),
        Colors.transparent,
      ],
      stops: const [0.0, 0.36, 1.0],
    ).createShader(rect);

    final paint = Paint()
      ..shader = shader
      ..style = PaintingStyle.fill;

    const rayCount = 24;
    const stepRad = (15 * math.pi) / 180;
    const sweepRad = (5 * math.pi) / 180;

    for (var i = 0; i < rayCount; i++) {
      canvas.drawArc(rect, i * stepRad, sweepRad, true, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AchievementRaysPainter oldDelegate) =>
      oldDelegate.color != color;
}
