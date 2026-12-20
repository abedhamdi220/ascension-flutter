import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/constants/foundation_skills.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/domain/age_calculator.dart';
import 'package:life_game/core/models/profile_model.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_theme_controller.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/onboarding/presentation/controllers/profile_controller.dart';
import 'package:life_game/features/settings/presentation/controllers/settings_controller.dart';
import 'package:life_game/core/constants/app_strings.dart';

import 'package:provider/provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({required this.onReplayOnboarding, super.key});

  final Future<void> Function() onReplayOnboarding;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final settings = context.watch<SettingsController>();
    final theme = context.watch<AppThemeController>();
    final profile = context.watch<ProfileController>().profile;
    final profileBirthDate = profile == null
        ? null
        : AgeCalculator.tryFromDayKey(profile.birthDay);
    final profileAge = profileBirthDate == null
        ? null
        : AgeCalculator.tryAgeOn(
      profileBirthDate,
      context.read<GuardedClock>().now(),
    );
    final allSkills = settings.skills;
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark ? AppColors.colorFF101114 : palette.background;
    final textPrimary = isDark ? AppColors.focusSchulteStatDarkForeground : AppColors.skillTreeHeroLightTitle;
    final textMuted = isDark ? AppColors.focusMutedDark : AppColors.focusMutedLight;
    final iconAccent = isDark ? AppColors.foundationSkillDarkIcon : AppColors.professionSkillLightIconColor;
    final badgeBg = isDark ? AppColors.skillTreeNodeIconBackground : AppColors.professionSkillLightIconBackground;
    final badgeBorder = isDark ? AppColors.skillTreeRingDarkBorder : AppColors.professionSkillLightIconBorder;
    final switchActiveTrack = isDark ? AppColors.onboardingDarkCycleSelectedBorder : AppColors.onboardingLightCycleSelectedBorder;
    final switchActiveThumb = isDark ? AppColors.onboardingDarkCycleSelectedForeground : AppColors.focusButtonLightText;
    final switchInactiveTrack = isDark ? AppColors.onboardingDarkCycleBackground : AppColors.colorFFE6DED2;
    final switchInactiveThumb = isDark ? AppColors.focusMutedDark : AppColors.focusMutedLight;
    final switchBorder = isDark ? AppColors.onboardingDarkCycleBorder : AppColors.planTaskLightBorder;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: scaffoldBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          strings.settings,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontFamily: AppFontFamilies.brand,
            fontWeight: FontWeight.w700,
            fontSize: AppSizes.font(21, min: 19, max: 22),
            color: isDark ? AppColors.focusSchulteHeaderDarkForeground : AppColors.focusSchulteStatLightForeground,
          ),
        ),
      ),
      body: AppContentWidth(
        maxWidth: 560,
        child: ListView(
          padding: AppSizes.screenPadding.copyWith(
            top: AppSizes.s8,
            bottom: AppSizes.s32,
          ),
          children: [
            _SettingsSectionHeading(
              title: strings.appearance,
              icon: Icons.palette_outlined,
            ),
            AppCard(
              flat: true,
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.editorialCardDarkBackground
                  : AppColors.editorialCardLightBackground,
              borderColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.editorialCardDarkBorder
                  : AppColors.editorialCardLightBorder,
              radius: AppSizes.scale(16),
              padding: EdgeInsets.all(AppSizes.s16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 300 ||
                      MediaQuery.textScalerOf(context).scale(14) > 17.5;
                  final description = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        theme.isDarkMode ? strings.darkMode : strings.lightMode,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      AppSizes.gapH4,
                      Text(
                        strings.appearanceDescription,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: textMuted,
                        ),
                      ),
                    ],
                  );

                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        description,
                        AppSizes.gapH8,
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: Switch.adaptive(
                            value: theme.isDarkMode,
                            activeThumbColor: switchActiveThumb,
                            activeTrackColor: switchActiveTrack,
                            inactiveThumbColor: switchInactiveThumb,
                            inactiveTrackColor: switchInactiveTrack,
                            trackOutlineColor: WidgetStateProperty.resolveWith(
                                  (states) => states.contains(WidgetState.selected)
                                  ? Colors.transparent
                                  : switchBorder,
                            ),
                            onChanged: (value) => _setDarkMode(context, value),
                          ),
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: description),
                      AppSizes.gapW12,
                      Switch.adaptive(
                        value: theme.isDarkMode,
                        activeThumbColor: switchActiveThumb,
                        activeTrackColor: switchActiveTrack,
                        inactiveThumbColor: switchInactiveThumb,
                        inactiveTrackColor: switchInactiveTrack,
                        trackOutlineColor: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.selected)
                              ? Colors.transparent
                              : switchBorder,
                        ),
                        onChanged: (value) => _setDarkMode(context, value),
                      ),
                    ],
                  );
                },
              ),
            ),
            AppSizes.gapH24,
            _SettingsSectionHeading(
              title: strings.eyeRestTime,
              icon: Icons.visibility_outlined,
            ),
            AppCard(
              flat: true,
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.editorialCardDarkBackground
                  : AppColors.editorialCardLightBackground,
              borderColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.editorialCardDarkBorder
                  : AppColors.editorialCardLightBorder,
              radius: AppSizes.scale(16),
              padding: EdgeInsets.all(AppSizes.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MergeSemantics(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            strings.eyeRestReminder,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Switch.adaptive(
                          value: settings.eyeBreakEnabled,
                          activeThumbColor: switchActiveThumb,
                          activeTrackColor: switchActiveTrack,
                          inactiveThumbColor: switchInactiveThumb,
                          inactiveTrackColor: switchInactiveTrack,
                          trackOutlineColor: WidgetStateProperty.resolveWith(
                                (states) => states.contains(WidgetState.selected)
                                ? Colors.transparent
                                : switchBorder,
                          ),
                          onChanged: (enabled) async {
                            try {
                              await settings.updateEyeBreakEnabled(enabled);
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(strings.saveFailed)),
                                );
                              }
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  AppSizes.gapH8,
                  Wrap(
                    spacing: AppSizes.s8,
                    runSpacing: AppSizes.s8,
                    children: EconomyConfig.eyeBreakEveryMinutesOptions.map((
                        minutes,
                        ) {
                      final selected = minutes == settings.eyeBreakEveryMinutes;
                      return ChoiceChip(
                        showCheckmark: false,
                        label: Text(strings.everyMinutes(minutes)),
                        selected: selected,
                        backgroundColor: isDark
                            ? AppColors.darkChipBackground
                            : AppColors.lightChipBackground,
                        selectedColor: isDark
                            ? AppColors.darkChipSelectedBackground
                            : AppColors.lightChipSelectedBackground,
                        side: BorderSide(
                          color: selected
                              ? (isDark
                              ? AppColors.darkChipSelectedBorder
                              : AppColors.lightChipSelectedBorder)
                              : (isDark
                              ? AppColors.darkChipBorder
                              : AppColors.lightChipBorder),
                        ),
                        labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: selected
                              ? (isDark
                              ? AppColors.darkChipSelectedText
                              : AppColors.lightChipSelectedText)
                              : (isDark
                              ? AppColors.darkChipText
                              : AppColors.lightChipText),
                          fontSize: AppSizes.font(12, min: 11, max: 13),
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSizes.s8,
                          vertical: AppSizes.s4,
                        ),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: const StadiumBorder(),
                        onSelected: (_) async {
                          try {
                            await settings.updateEyeBreakEveryMinutes(minutes);
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(strings.saveFailed)),
                              );
                            }
                          }
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            AppSizes.gapH12,
            AppCard(
              flat: true,
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.editorialCardDarkBackground
                  : AppColors.editorialCardLightBackground,
              borderColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.editorialCardDarkBorder
                  : AppColors.editorialCardLightBorder,
              radius: AppSizes.scale(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.dailyRankRequirementsTitle,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  AppSizes.gapH4,
                  Text(
                    strings.dailyRankRequirementsHint,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: textMuted,
                    ),
                  ),
                  AppSizes.gapH12,
                  _RankThresholdRow(
                    label: strings.epicSalesRequirementLabel,
                    value: settings.epicMinSalesAmount,
                    textPrimary: textPrimary,
                    onChanged: (next) async {
                      try {
                        await settings.updateEpicMinSalesAmount(next);
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(strings.saveFailed)),
                          );
                        }
                      }
                    },
                  ),
                  AppSizes.gapH8,
                  _RankThresholdRow(
                    label: strings.legendaryHeartRequirementLabel,
                    value: settings.legendaryMinHeartSkillXp,
                    textPrimary: textPrimary,
                    onChanged: (next) async {
                      try {
                        await settings.updateLegendaryMinHeartSkillXp(next);
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(strings.saveFailed)),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
            AppSizes.gapH24,
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: _SettingsSectionHeading(
                    title: strings.spendActivities,
                    icon: Icons.bolt_outlined,
                  ),
                ),
                IconButton(
                  tooltip: strings.addActivity,
                  onPressed: () => _showSpendDialog(context),
                  icon: AppSvgIcon(
                    AppAssets.iconPlusCircle,
                    size: AppSizes.iconM,
                    color: iconAccent,
                  ),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.only(bottom: AppSizes.s8),
              child: Text(
                strings.spendActivitiesDescription,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: textMuted,
                ),
              ),
            ),
            if (settings.activities.isEmpty)
              AppCard(
                flat: true,
                backgroundColor: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.editorialCardDarkBackground
                    : AppColors.editorialCardLightBackground,
                borderColor: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.editorialCardDarkBorder
                    : AppColors.editorialCardLightBorder,
                radius: AppSizes.scale(16),
                child: Text(
                  strings.noSpendActivities,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              )
            else
              ...settings.activities.map(
                    (item) => Padding(
                  padding: EdgeInsets.only(bottom: AppSizes.s8),
                  child: _SpendActivityCard(
                    item: item,
                    onEdit: () => _showSpendDialog(context, item: item),
                    onArchive: () => _confirmArchive(context, item),
                  ),
                ),
              ),
            AppSizes.gapH24,
            _SettingsSectionHeading(
              title: strings.activityPoints,
              icon: Icons.stars_outlined,
            ),
            Padding(
              padding: EdgeInsets.only(bottom: AppSizes.s8),
              child: Text(
                strings.activityPointsDescription,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: textMuted,
                ),
              ),
            ),
            ...allSkills.map((skill) {
              final activities = _bonusActivitiesFor(strings, skill);
              if (activities.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: EdgeInsets.only(bottom: AppSizes.s8),
                child: _SkillActivityBonusCard(
                  skillName: _presetSkillName(strings, skill),
                  activities: activities,
                ),
              );
            }),
            AppSizes.gapH24,
            _SettingsSectionHeading(
              title: strings.personalInformation,
              icon: Icons.person_outline_rounded,
            ),
            AppCard(
              flat: true,
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.editorialCardDarkBackground
                  : AppColors.editorialCardLightBackground,
              borderColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.editorialCardDarkBorder
                  : AppColors.editorialCardLightBorder,
              radius: AppSizes.scale(16),
              padding: EdgeInsets.all(AppSizes.s16),
              onTap: () => _showProfileDialog(context, profile),
              child: Row(
                children: [
                  Container(
                    width: AppSizes.scale(42),
                    height: AppSizes.scale(42),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(AppSizes.radiusInput),
                      border: Border.all(color: badgeBorder),
                    ),
                    child: Center(
                      child: AppSvgIcon(
                        AppAssets.iconUser,
                        size: AppSizes.iconM,
                        color: iconAccent,
                      ),
                    ),
                  ),
                  AppSizes.gapW12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile?.name ?? strings.profileNotAvailable,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (profileAge != null) ...[
                          AppSizes.gapH4,
                          Text(
                            strings.ageYears(profileAge),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  AppSizes.gapW8,
                  Icon(
                    Icons.chevron_right_rounded,
                    size: AppSizes.iconM,
                    color: textMuted,
                  ),
                ],
              ),
            ),
            AppSizes.gapH24,
            _SettingsSectionHeading(
              title: strings.replayOnboarding,
              icon: Icons.replay_rounded,
            ),
            AppCard(
              flat: true,
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.editorialCardDarkBackground
                  : AppColors.editorialCardLightBackground,
              borderColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.editorialCardDarkBorder
                  : AppColors.editorialCardLightBorder,
              radius: AppSizes.scale(16),
              padding: EdgeInsets.all(AppSizes.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.replayKeepsData,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: textMuted,
                    ),
                  ),
                  AppSizes.gapH12,
                  OutlinedButton.icon(
                    onPressed: () => _handleReplayOnboarding(context),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: isDark
                          ? AppColors.darkOutlineButtonBackground
                          : AppColors.lightOutlineButtonBackground,
                      foregroundColor: isDark
                          ? AppColors.darkOutlineButtonText
                          : AppColors.lightOutlineButtonText,
                      side: BorderSide(
                        color: isDark
                            ? AppColors.darkOutlineButtonBorder
                            : AppColors.lightOutlineButtonBorder,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusButton),
                      ),
                    ),
                    icon: AppSvgIcon(
                      AppAssets.iconReplay,
                      size: AppSizes.iconM,
                      color: isDark
                          ? AppColors.darkOutlineButtonText
                          : AppColors.lightOutlineButtonText,
                    ),
                    label: Text(strings.replayOnboarding),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setDarkMode(BuildContext context, bool value) async {
    try {
      await context.read<AppThemeController>().setDarkMode(value);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.instance.saveFailed)),
      );
    }
  }

  Future<void> _showSpendDialog(BuildContext context, {SpendItemModel? item}) {
    return showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (_) => _SpendActivityDialog(item: item),
    );
  }

  Future<void> _confirmArchive(
      BuildContext context,
      SpendItemModel item,
      ) async {
    final strings = AppStrings.instance;
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.archiveActivity),
        content: Text(strings.archiveActivityConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(strings.archive),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await context.read<SettingsController>().archiveActivity(item.id);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.saveFailed)));
    }
  }

  Future<void> _handleReplayOnboarding(BuildContext context) async {
    try {
      await onReplayOnboarding();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppStrings.instance.saveFailed)));
    }
  }

  Future<void> _showProfileDialog(BuildContext context, ProfileModel? profile) {
    return showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (_) => _ProfileEditDialog(profile: profile),
    );
  }
}

class _SettingsSectionHeading extends StatelessWidget {
  const _SettingsSectionHeading({
    required this.title,
    required this.icon,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeBg = isDark ? AppColors.skillTreeNodeIconBackground : AppColors.professionSkillLightIconBackground;
    final badgeBorder = isDark ? AppColors.skillTreeRingDarkBorder : AppColors.professionSkillLightIconBorder;
    final badgeIcon = isDark ? AppColors.foundationSkillDarkIcon : AppColors.professionSkillLightIconColor;
    return Padding(
      padding: EdgeInsets.only(bottom: AppSizes.s8),
      child: Row(
        children: [
          Container(
            width: AppSizes.scale(32),
            height: AppSizes.scale(32),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(AppSizes.radiusInput),
              border: Border.all(color: badgeBorder),
            ),
            child: Icon(icon, size: AppSizes.iconS, color: badgeIcon),
          ),
          SizedBox(width: AppSizes.s10),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: isDark ? AppColors.focusSchulteStatDarkForeground : AppColors.skillTreeHeroLightTitle,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpendActivityCard extends StatelessWidget {
  const _SpendActivityCard({
    required this.item,
    required this.onEdit,
    required this.onArchive,
  });

  final SpendItemModel item;
  final VoidCallback onEdit;
  final VoidCallback onArchive;

  String get _name => item.name;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeBg = isDark ? AppColors.skillTreeNodeIconBackground : AppColors.professionSkillLightIconBackground;
    final badgeBorder = isDark ? AppColors.skillTreeRingDarkBorder : AppColors.professionSkillLightIconBorder;
    final iconAccent = isDark ? AppColors.foundationSkillDarkIcon : AppColors.professionSkillLightIconColor;
    final textPrimary = isDark ? AppColors.focusSchulteStatDarkForeground : AppColors.skillTreeHeroLightTitle;
    final textMuted = isDark ? AppColors.focusMutedDark : AppColors.focusMutedLight;
    return AppCard(
      flat: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.editorialCardDarkBackground
          : AppColors.editorialCardLightBackground,
      borderColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.editorialCardDarkBorder
          : AppColors.editorialCardLightBorder,
      radius: AppSizes.scale(16),
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.s16,
        vertical: AppSizes.s12,
      ),
      child: Row(
        children: [
          Container(
            width: AppSizes.s40,
            height: AppSizes.s40,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(AppSizes.radiusInput),
              border: Border.all(color: badgeBorder),
            ),
            child: Center(
              child: AppSvgIcon(
                AppAssets.iconBolt,
                size: AppSizes.iconM,
                color: iconAccent,
              ),
            ),
          ),
          AppSizes.gapW12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _name,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  strings.lossPerTenMinutes(item.lossPer10Min),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: textMuted,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            iconColor: textMuted,
            onSelected: (value) => value == 'edit' ? onEdit() : onArchive(),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'edit', child: Text(strings.edit)),
              PopupMenuItem(value: 'archive', child: Text(strings.archive)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkillActivityBonusCard extends StatelessWidget {
  const _SkillActivityBonusCard({
    required this.skillName,
    required this.activities,
  });

  final String skillName;
  final List<_SkillBonusActivity> activities;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final settings = context.watch<SettingsController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.focusSchulteStatDarkForeground : AppColors.skillTreeHeroLightTitle;
    final textMuted = isDark ? AppColors.focusMutedDark : AppColors.focusMutedLight;
    final iconAccent = isDark ? AppColors.foundationSkillDarkIcon : AppColors.professionSkillLightIconColor;
    final menuBg = isDark
        ? AppColors.editorialCardDarkBackground
        : AppColors.editorialCardLightBackground;
    return AppCard(
      flat: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.editorialCardDarkBackground
          : AppColors.editorialCardLightBackground,
      borderColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.editorialCardDarkBorder
          : AppColors.editorialCardLightBorder,
      radius: AppSizes.scale(16),
      padding: EdgeInsets.symmetric(horizontal: AppSizes.s12),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: iconAccent,
        collapsedIconColor: textMuted,
        title: Text(
          skillName,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        children: activities.map((activity) {
          final value = settings.activityBonusXpFor(activity.key);
          return Padding(
            padding: EdgeInsets.only(bottom: AppSizes.s8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact =
                    constraints.maxWidth < 300 ||
                        MediaQuery.textScalerOf(context).scale(14) > 17.5;
                final bonusDropdown = DropdownButton<int>(
                  value: value,
                  dropdownColor: menuBg,
                  iconEnabledColor: iconAccent,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: iconAccent,
                    fontWeight: FontWeight.w600,
                  ),
                  underline: const SizedBox.shrink(),
                  isDense: true,
                  items: List.generate(
                    EconomyConfig.activityBonusMax -
                        EconomyConfig.activityBonusMin +
                        1,
                        (index) {
                      final bonus = index + EconomyConfig.activityBonusMin;
                      return DropdownMenuItem<int>(
                        value: bonus,
                        child: Text(strings.bonusXpShort(bonus)),
                      );
                    },
                  ),
                  onChanged: (next) {
                    if (next != null) {
                      unawaited(_saveBonus(context, activity.key, next));
                    }
                  },
                );
                final activityName = Text(
                  activity.name,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: textMuted,
                  ),
                );

                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      activityName,
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: bonusDropdown,
                      ),
                    ],
                  );
                }

                return Row(
                  children: [Expanded(child: activityName), bonusDropdown],
                );
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}

Future<void> _saveBonus(
    BuildContext context,
    String activityKey,
    int bonusXp,
    ) async {
  try {
    await context.read<SettingsController>().setActivityBonusXp(
      activityKey,
      bonusXp,
    );
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppStrings.instance.saveFailed)));
    }
  }
}

class _SkillBonusActivity {
  const _SkillBonusActivity({required this.name, required this.key});
  final String name;
  final String key;
}

String _presetSkillName(AppStrings strings, SkillModel skill) {
  if (skill.kind == SkillKindEnum.foundation && skill.systemKey != null) {
    for (final preset in FoundationSkills.all) {
      if (preset.systemKey == skill.systemKey) {
        return strings.presetName(preset.nameKey, skill.name);
      }
    }
    return skill.name;
  }
  return strings.presetName(skill.presetKey, skill.name);
}

List<_SkillBonusActivity> _bonusActivitiesFor(
    AppStrings strings,
    SkillModel skill,
    ) {
  final activities = <_SkillBonusActivity>[];
  if (skill.kind == SkillKindEnum.foundation && skill.isFixedFoundation) {
    for (final preset in FoundationSkills.all) {
      if (preset.systemKey != skill.systemKey) continue;
      activities.addAll(
        preset.activities.map(
              (activity) => _SkillBonusActivity(
            name: strings.presetName(activity.presetKey, activity.presetKey),
            key: SkillActivityKey.foundation(
              skill.systemKey!,
              activity.presetKey,
            ),
          ),
        ),
      );
      break;
    }
  }
  activities.addAll(
    skill.customActivities.map(
          (activity) => _SkillBonusActivity(
        name: activity,
        key: SkillActivityKey.custom(skill.id, activity),
      ),
    ),
  );
  return activities;
}

class _SpendActivityDialog extends StatefulWidget {
  const _SpendActivityDialog({this.item});
  final SpendItemModel? item;

  @override
  State<_SpendActivityDialog> createState() => _SpendActivityDialogState();
}

class _SpendActivityDialogState extends State<_SpendActivityDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _lossController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item?.name ?? '');
    _lossController = TextEditingController(
      text: (widget.item?.lossPer10Min ?? EconomyConfig.spendLossMin)
          .toString(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _lossController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await context.read<SettingsController>().saveActivity(
        id: widget.item?.id,
        name: _nameController.text,
        lossPer10Min: int.parse(_lossController.text),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(AppStrings.instance.saveFailed)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    return AlertDialog(
      title: Text(
        widget.item == null ? strings.addActivity : strings.editActivity,
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(labelText: strings.activityName),
                validator: (value) => value == null || value.trim().isEmpty
                    ? strings.nameRequired
                    : null,
              ),
              AppSizes.gapH12,
              TextFormField(
                controller: _lossController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: strings.lossPerTenMinutesLabel,
                  helperText: strings.lossRangeHint(
                    EconomyConfig.spendLossMin,
                    EconomyConfig.spendLossMax,
                  ),
                ),
                validator: (value) {
                  final number = int.tryParse(value ?? '');
                  if (number == null ||
                      number < EconomyConfig.spendLossMin ||
                      number > EconomyConfig.spendLossMax) {
                    return strings.lossRangeError(
                      EconomyConfig.spendLossMin,
                      EconomyConfig.spendLossMax,
                    );
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          style: _saving
              ? FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            disabledBackgroundColor: Theme.of(context).colorScheme.primary,
            disabledForegroundColor: Theme.of(context).colorScheme.onPrimary,
          )
              : null,
          child: _saving
              ? AppButtonLoadingIndicator(
            color: Theme.of(context).colorScheme.onPrimary,
            size: AppSizes.scale(18),
          )
              : Text(strings.save),
        ),
      ],
    );
  }
}

class _ProfileEditDialog extends StatefulWidget {
  const _ProfileEditDialog({required this.profile});
  final ProfileModel? profile;

  @override
  State<_ProfileEditDialog> createState() => _ProfileEditDialogState();
}

class _ProfileEditDialogState extends State<_ProfileEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late DateTime _birthDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _nameController = TextEditingController(text: profile?.name ?? '');
    final savedBirthDate = profile == null
        ? null
        : AgeCalculator.tryFromDayKey(profile.birthDay);
    if (savedBirthDate != null) {
      _birthDate = savedBirthDate;
    } else {
      final now = context.read<GuardedClock>().now();
      final targetYear = now.year - 18;
      final lastDayOfMonth = DateTime(targetYear, now.month + 1, 0).day;
      _birthDate = DateTime(
        targetYear,
        now.month,
        now.day.clamp(1, lastDayOfMonth).toInt(),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final now = context.read<GuardedClock>().now();
    final date = await showDatePicker(
      context: context,
      initialDate: _birthDate,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (date != null && mounted) setState(() => _birthDate = date);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await context.read<ProfileController>().saveProfile(
        name: _nameController.text,
        birthDate: _birthDate,
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(AppStrings.instance.saveFailed)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.profile == null
            ? 'Add personal information'
            : strings.editPersonalInformation,
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(labelText: strings.fullName),
              validator: (value) => value == null || value.trim().isEmpty
                  ? strings.nameRequired
                  : null,
            ),
            AppSizes.gapH12,
            AppCard(
              flat: true,
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.editorialCardDarkBackground
                  : AppColors.editorialCardLightBackground,
              borderColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.editorialCardDarkBorder
                  : AppColors.editorialCardLightBorder,
              radius: AppSizes.scale(16),
              onTap: _selectDate,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final formattedDate = MaterialLocalizations.of(context)
                      .formatMediumDate(_birthDate);
                  final ageLabel = strings.ageYears(
                    AgeCalculator.ageOn(
                      _birthDate,
                      context.read<GuardedClock>().now(),
                    ),
                  );
                  final compact =
                      constraints.maxWidth < 300 ||
                          MediaQuery.textScalerOf(context).scale(14) > 17.5;
                  final dateContent = Row(
                    mainAxisSize: compact ? MainAxisSize.max : MainAxisSize.min,
                    children: [
                      AppSvgIcon(AppAssets.iconCalendar, size: AppSizes.iconM),
                      AppSizes.gapW8,
                      Flexible(child: Text(formattedDate)),
                    ],
                  );

                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        dateContent,
                        AppSizes.gapH8,
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: Text(ageLabel),
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: dateContent),
                      AppSizes.gapW8,
                      Text(ageLabel),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          style: _saving
              ? FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            disabledBackgroundColor: Theme.of(context).colorScheme.primary,
            disabledForegroundColor: Theme.of(context).colorScheme.onPrimary,
          )
              : null,
          child: _saving
              ? AppButtonLoadingIndicator(
            color: Theme.of(context).colorScheme.onPrimary,
            size: AppSizes.scale(18),
          )
              : Text(strings.save),
        ),
      ],
    );
  }
}
class _RankThresholdRow extends StatelessWidget {
  const _RankThresholdRow({
    required this.label,
    required this.value,
    required this.textPrimary,
    required this.onChanged,
  });

  final String label;
  final int value;
  final Color textPrimary;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: textPrimary,
            ),
          ),
        ),
        IconButton(
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        IconButton(
          onPressed: () => onChanged(value + 1),
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}
