import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/profile/presentation/controllers/achievement_controller.dart';
import 'package:life_game/features/profile/presentation/widgets/responsive_achievement_grid.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  static const Color _darkScaffoldBg = AppColors.colorFF101114;
  static const Color _darkTitleText = AppColors.focusSchulteHeaderDarkForeground;
  static const Color _lightTitleText = AppColors.focusSchulteStatLightForeground;

  String _name(AppStrings strings, String key) => switch (key) {
    'first_step' => strings.achievementFirstStep,
    'focus_master' => strings.achievementFocusMaster,
    'skill_builder' => strings.achievementSkillBuilder,
    'entrepreneur' => strings.achievementEntrepreneur,
    'consistency' => strings.achievementConsistency,
    'goal_master' => strings.achievementGoalMaster,
    _ => key,
  };

  String _description(AppStrings strings, String key) => switch (key) {
    'first_step' => strings.achievementFirstStepDescription,
    'focus_master' => strings.achievementFocusMasterDescription,
    'skill_builder' => strings.achievementSkillBuilderDescription,
    'entrepreneur' => strings.achievementEntrepreneurDescription,
    'consistency' => strings.achievementConsistencyDescription,
    'goal_master' => strings.achievementGoalMasterDescription,
    _ => '',
  };

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final controller = context.watch<AchievementController>();
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark ? _darkScaffoldBg : palette.background;
    final cardBg = isDark
        ? AppColors.editorialCardDarkBackground
        : AppColors.editorialCardLightBackground;
    final cardBorder = isDark
        ? AppColors.editorialCardDarkBorder
        : AppColors.editorialCardLightBorder;
    final accentGold = isDark
        ? AppColors.onboardingLightCycleSelectedBorder
        : AppColors.focusSchulteStatLightAccent;
    final unlockedBorder = isDark
        ? AppColors.onboardingDarkCycleSelectedBorder
        : AppColors.onboardingLightCycleSelectedBorder;
    final chipBg = isDark
        ? AppColors.darkChipSelectedBackground
        : AppColors.lightChipSelectedBackground;
    final chipBorder = isDark
        ? AppColors.darkChipSelectedBorder
        : AppColors.lightChipSelectedBorder;
    final chipText = isDark
        ? AppColors.darkChipSelectedText
        : AppColors.lightChipSelectedText;
    final textPrimary = isDark
        ? AppColors.focusSchulteStatDarkForeground
        : AppColors.skillTreeHeroLightTitle;
    final textMuted = isDark
        ? AppColors.focusMutedDark
        : AppColors.focusMutedLight;
    final ringTrack = isDark
        ? AppColors.skillTreeNodeDarkBorder
        : AppColors.skillTreeRingLightTrack;
    final ringInnerUnlocked = isDark
        ? AppColors.skillTreeNodeIconBackground
        : AppColors.professionSkillLightIconBackground;
    final ringInnerLocked = isDark
        ? AppColors.colorFF1D1E22
        : AppColors.colorFFF2ECE2;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: scaffoldBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          strings.achievementsTitle,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontFamily: AppFontFamilies.brand,
            fontWeight: FontWeight.w700,
            fontSize: AppSizes.font(21, min: 19, max: 22),
            color: isDark ? _darkTitleText : _lightTitleText,
          ),
        ),
      ),
      body: AppContentWidth(
        maxWidth: 480,
        child: RefreshIndicator(
          onRefresh: controller.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSizes.s16,
              AppSizes.s12,
              AppSizes.s16,
              AppSizes.s32,
            ),
            children: [
              AppCard(
                flat: true,
                backgroundColor: cardBg,
                borderColor: unlockedBorder,
                radius: AppSizes.scale(16),
                padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.s16,
                  vertical: AppSizes.scale(18),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          '${controller.streak.current}',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                            fontFamily: AppFontFamilies.brand,
                            color: chipText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        AppSizes.gapW8,
                        AppSvgIcon(
                          AppAssets.iconFlame,
                          size: AppSizes.scale(26),
                          color: accentGold,
                        ),
                      ],
                    ),
                    AppSizes.gapH4,
                    Text(
                      strings.achievementsStreakSummary(
                        controller.nextStreakMilestone,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    AppSizes.gapH4,
                    Text(
                      strings.achievementsBestStreak(controller.streak.best),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              AppSizes.gapH16,
              Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.achievementsTitle,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSizes.s10,
                      vertical: AppSizes.scale(5),
                    ),
                    decoration: BoxDecoration(
                      color: chipBg,
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                      border: Border.all(color: chipBorder),
                    ),
                    child: Text(
                      '${controller.unlockedCount} / ${controller.totalCount}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: chipText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              AppSizes.gapH10,
              ResponsiveAchievementGrid(
                itemCount: controller.definitions.length,
                itemBuilder: (context, index) {
                  final definition = controller.definitions[index];
                  final unlockedAt = controller.unlockedAtFor(definition.key);
                  final unlocked = unlockedAt != null;
                  final date = unlockedAt == null
                      ? null
                      : DateFormat('MMM d, yyyy', 'en').format(
                          DateTime.fromMillisecondsSinceEpoch(
                            unlockedAt,
                            isUtc: true,
                          ).toLocal(),
                        );
                  return Opacity(
                    // V11.4 design spec: locked achievements render at 0.45 opacity
                    opacity: unlocked ? 1.0 : 0.45,
                    child: AppCard(
                      flat: true,
                      backgroundColor: cardBg,
                      borderColor: unlocked ? unlockedBorder : cardBorder,
                      radius: AppSizes.scale(16),
                      padding: EdgeInsetsDirectional.fromSTEB(
                        AppSizes.s12,
                        AppSizes.s14,
                        AppSizes.s12,
                        AppSizes.s14,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Tooltip(
                            message: date ?? strings.achievementsLocked,
                            child: LevelRing(
                              value: unlocked ? 1 : 0,
                              size: AppSizes.scale(56),
                              strokeWidth: AppSizes.scale(4),
                              innerInset: AppSizes.scale(10),
                              color: accentGold,
                              trackColor: ringTrack,
                              innerColor: unlocked
                                  ? ringInnerUnlocked
                                  : ringInnerLocked,
                              showGlow: false,
                              child: AppSvgIcon(
                                unlocked
                                    ? AppAssets.iconTrophy
                                    : AppAssets.iconLock,
                                size: AppSizes.scale(unlocked ? 22 : 18),
                                color: unlocked ? accentGold : textMuted,
                              ),
                            ),
                          ),
                          AppSizes.gapH10,
                          Text(
                            _name(strings, definition.key),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                              color: unlocked ? textPrimary : textMuted,
                              fontWeight: unlocked
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                          AppSizes.gapH4,
                          Text(
                            _description(strings, definition.key),
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: textMuted),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              if (controller.error != null) ...[
                AppSizes.gapH12,
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.async_errorBody,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: palette.danger),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => controller.refresh(),
                      icon: const Icon(Icons.refresh),
                      label: Text(strings.async_retry),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
