import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/age_calculator.dart';
import 'package:life_game/core/models/profile_model.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_theme_controller.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/onboarding/presentation/controllers/profile_controller.dart';
import 'package:life_game/core/services/session_notification_service.dart';
import 'package:life_game/features/settings/presentation/controllers/settings_controller.dart';
import 'package:life_game/features/settings/presentation/widgets/profile_edit_dialog.dart';
import 'package:life_game/features/settings/presentation/widgets/rank_threshold_row.dart';
import 'package:life_game/features/settings/presentation/widgets/settings_section_heading.dart';
import 'package:life_game/features/settings/presentation/widgets/skill_activity_bonus_card.dart';
import 'package:life_game/features/settings/presentation/widgets/spend_activity_widgets.dart';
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
    final textPrimary = isDark
        ? AppColors.focusSchulteStatDarkForeground
        : AppColors.skillTreeHeroLightTitle;
    final textMuted = isDark
        ? AppColors.focusMutedDark
        : AppColors.focusMutedLight;
    final iconAccent = isDark
        ? AppColors.foundationSkillDarkIcon
        : AppColors.professionSkillLightIconColor;
    final badgeBg = isDark
        ? AppColors.skillTreeNodeIconBackground
        : AppColors.professionSkillLightIconBackground;
    final badgeBorder = isDark
        ? AppColors.skillTreeRingDarkBorder
        : AppColors.professionSkillLightIconBorder;
    final switchActiveTrack = isDark
        ? AppColors.onboardingDarkCycleSelectedBorder
        : AppColors.onboardingLightCycleSelectedBorder;
    final switchActiveThumb = isDark
        ? AppColors.onboardingDarkCycleSelectedForeground
        : AppColors.focusButtonLightText;
    final switchInactiveTrack = isDark
        ? AppColors.onboardingDarkCycleBackground
        : AppColors.colorFFE6DED2;
    final switchInactiveThumb = isDark
        ? AppColors.focusMutedDark
        : AppColors.focusMutedLight;
    final switchBorder = isDark
        ? AppColors.onboardingDarkCycleBorder
        : AppColors.planTaskLightBorder;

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
            color: isDark
                ? AppColors.focusSchulteHeaderDarkForeground
                : AppColors.focusSchulteStatLightForeground,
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
            SettingsSectionHeading(
              title: strings.appearance,
              icon: Icons.palette_outlined,
            ),
            AppCard(
              flat: true,
              backgroundColor: palette.cardBackground,
              borderColor: palette.cardBorder,
              radius: AppSizes.scale(16),
              padding: EdgeInsets.all(AppSizes.s16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact =
                      constraints.maxWidth < 300 ||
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
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: textMuted),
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
            SettingsSectionHeading(
              title: strings.eyeRestTime,
              icon: Icons.visibility_outlined,
            ),
            AppCard(
              flat: true,
              backgroundColor: palette.cardBackground,
              borderColor: palette.cardBorder,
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
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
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
                              final granted = await settings
                                  .updateEyeBreakEnabled(enabled);
                              if (enabled && !granted && context.mounted) {
                                final sessionNotifications = context
                                    .read<SessionNotificationService>();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text(
                                      'Notifications are disabled. Enable them in system settings for reminders.',
                                    ),
                                    action: SnackBarAction(
                                      label: 'Settings',
                                      onPressed: () {
                                        sessionNotifications
                                            .openNotificationSettings();
                                      },
                                    ),
                                  ),
                                );
                              }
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
                        backgroundColor: palette.chipBackground,
                        selectedColor: palette.chipSelectedBackground,
                        side: BorderSide(
                          color: selected
                              ? palette.chipSelectedBorder
                              : palette.chipBorder,
                        ),
                        labelStyle: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: selected
                                  ? palette.chipSelectedText
                                  : palette.chipText,
                              fontSize: AppSizes.font(12, min: 11, max: 13),
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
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
            AppSizes.gapH24,
            SettingsSectionHeading(
              title: strings.sessionNotifications,
              icon: Icons.notifications_active_outlined,
            ),
            AppCard(
              flat: true,
              backgroundColor: palette.cardBackground,
              borderColor: palette.cardBorder,
              radius: AppSizes.scale(16),
              padding: EdgeInsets.all(AppSizes.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.sessionNotificationsDescription,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: textMuted),
                  ),
                  AppSizes.gapH12,
                  _SessionNotificationToggle(
                    title: strings.spendSessionNotifications,
                    description: strings.spendSessionNotificationsDescription,
                    value: settings.spendNotificationsEnabled,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                    activeThumbColor: switchActiveThumb,
                    activeTrackColor: switchActiveTrack,
                    inactiveThumbColor: switchInactiveThumb,
                    inactiveTrackColor: switchInactiveTrack,
                    switchBorder: switchBorder,
                    onChanged: (enabled) => _updateSessionNotification(
                      context,
                      settings.updateSpendNotificationsEnabled,
                      enabled,
                    ),
                  ),
                  Divider(color: palette.cardBorder, height: AppSizes.s24),
                  _SessionNotificationToggle(
                    title: strings.chessSessionNotifications,
                    description: strings.chessSessionNotificationsDescription,
                    value: settings.chessNotificationsEnabled,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                    activeThumbColor: switchActiveThumb,
                    activeTrackColor: switchActiveTrack,
                    inactiveThumbColor: switchInactiveThumb,
                    inactiveTrackColor: switchInactiveTrack,
                    switchBorder: switchBorder,
                    onChanged: (enabled) => _updateSessionNotification(
                      context,
                      settings.updateChessNotificationsEnabled,
                      enabled,
                    ),
                  ),
                  Divider(color: palette.cardBorder, height: AppSizes.s24),
                  _SessionNotificationToggle(
                    title: strings.skillSessionNotifications,
                    description: strings.skillSessionNotificationsDescription,
                    value: settings.skillNotificationsEnabled,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                    activeThumbColor: switchActiveThumb,
                    activeTrackColor: switchActiveTrack,
                    inactiveThumbColor: switchInactiveThumb,
                    inactiveTrackColor: switchInactiveTrack,
                    switchBorder: switchBorder,
                    onChanged: (enabled) => _updateSessionNotification(
                      context,
                      settings.updateSkillNotificationsEnabled,
                      enabled,
                    ),
                  ),
                  Divider(color: palette.cardBorder, height: AppSizes.s24),
                  _ExactAlarmStatusRow(
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                  ),
                ],
              ),
            ),
            AppSizes.gapH12,
            AppCard(
              flat: true,
              backgroundColor: palette.cardBackground,
              borderColor: palette.cardBorder,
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
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: textMuted),
                  ),
                  AppSizes.gapH12,
                  RankThresholdRow(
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
                  RankThresholdRow(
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
                  child: SettingsSectionHeading(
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
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: textMuted),
              ),
            ),
            if (settings.activities.isEmpty)
              AppCard(
                flat: true,
                backgroundColor: palette.cardBackground,
                borderColor: palette.cardBorder,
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
                  child: SpendActivityCard(
                    item: item,
                    onEdit: () => _showSpendDialog(context, item: item),
                    onArchive: () => _confirmArchive(context, item),
                  ),
                ),
              ),
            AppSizes.gapH24,
            SettingsSectionHeading(
              title: strings.activityPoints,
              icon: Icons.stars_outlined,
            ),
            Padding(
              padding: EdgeInsets.only(bottom: AppSizes.s8),
              child: Text(
                strings.activityPointsDescription,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: textMuted),
              ),
            ),
            ...allSkills.map((skill) {
              final activities = bonusActivitiesFor(strings, skill);
              if (activities.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: EdgeInsets.only(bottom: AppSizes.s8),
                child: SkillActivityBonusCard(
                  skillName: presetSkillName(strings, skill),
                  activities: activities,
                ),
              );
            }),
            AppSizes.gapH24,
            SettingsSectionHeading(
              title: strings.personalInformation,
              icon: Icons.person_outline_rounded,
            ),
            AppCard(
              flat: true,
              backgroundColor: palette.cardBackground,
              borderColor: palette.cardBorder,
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
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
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
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: textMuted),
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
            SettingsSectionHeading(
              title: strings.replayOnboarding,
              icon: Icons.replay_rounded,
            ),
            AppCard(
              flat: true,
              backgroundColor: palette.cardBackground,
              borderColor: palette.cardBorder,
              radius: AppSizes.scale(16),
              padding: EdgeInsets.all(AppSizes.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.replayKeepsData,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: textMuted),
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
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusButton,
                        ),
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

  Future<void> _updateSessionNotification(
    BuildContext context,
    Future<void> Function(bool enabled) update,
    bool enabled,
  ) async {
    final strings = AppStrings.instance;
    try {
      await update(enabled);
      if (!enabled || !context.mounted) return;
      final notifications = context.read<SessionNotificationService>();
      if (!await notifications.areNotificationsEnabled() && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'App notifications are blocked in Android settings.',
            ),
            action: SnackBarAction(
              label: 'Settings',
              onPressed: () => notifications.openNotificationSettings(),
            ),
          ),
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.saveFailed)));
    }
  }

  Future<void> _setDarkMode(BuildContext context, bool value) async {
    try {
      await context.read<AppThemeController>().setDarkMode(value);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppStrings.instance.saveFailed)));
    }
  }

  Future<void> _showSpendDialog(BuildContext context, {SpendItemModel? item}) {
    return showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (_) => SpendActivityDialog(item: item),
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
      builder: (_) => ProfileEditDialog(profile: profile),
    );
  }
}

class _SessionNotificationToggle extends StatelessWidget {
  const _SessionNotificationToggle({
    required this.title,
    required this.description,
    required this.value,
    required this.textPrimary,
    required this.textMuted,
    required this.activeThumbColor,
    required this.activeTrackColor,
    required this.inactiveThumbColor,
    required this.inactiveTrackColor,
    required this.switchBorder,
    required this.onChanged,
  });

  final String title;
  final String description;
  final bool value;
  final Color textPrimary;
  final Color textMuted;
  final Color activeThumbColor;
  final Color activeTrackColor;
  final Color inactiveThumbColor;
  final Color inactiveTrackColor;
  final Color switchBorder;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final descriptionContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(color: textPrimary, fontWeight: FontWeight.w600),
        ),
        AppSizes.gapH4,
        Text(
          description,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: textMuted),
        ),
      ],
    );

    return MergeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth < 340 ||
              MediaQuery.textScalerOf(context).scale(14) > 18;
          final toggle = Switch.adaptive(
            value: value,
            activeThumbColor: activeThumbColor,
            activeTrackColor: activeTrackColor,
            inactiveThumbColor: inactiveThumbColor,
            inactiveTrackColor: inactiveTrackColor,
            trackOutlineColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? Colors.transparent
                  : switchBorder,
            ),
            onChanged: onChanged,
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                descriptionContent,
                AppSizes.gapH8,
                Align(alignment: AlignmentDirectional.centerEnd, child: toggle),
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: descriptionContent),
              AppSizes.gapW12,
              toggle,
            ],
          );
        },
      ),
    );
  }
}

class _ExactAlarmStatusRow extends StatefulWidget {
  const _ExactAlarmStatusRow({
    required this.textPrimary,
    required this.textMuted,
  });

  final Color textPrimary;
  final Color textMuted;

  @override
  State<_ExactAlarmStatusRow> createState() => _ExactAlarmStatusRowState();
}

class _ExactAlarmStatusRowState extends State<_ExactAlarmStatusRow>
    with WidgetsBindingObserver {
  bool? _canScheduleExact;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    try {
      final service = context.read<SessionNotificationService>();
      final allowed = await service.canScheduleExactAlarms();
      if (!mounted) return;
      setState(() => _canScheduleExact = allowed);
    } on ProviderNotFoundException {
      // Widget tests may omit SessionNotificationService.
    }
  }

  Future<void> _openSettings() async {
    final service = context.read<SessionNotificationService>();
    final opened = await service.openExactAlarmSettings();
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open alarm settings. You can enable Alarms & reminders in system app settings.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final allowed = _canScheduleExact;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Exact alarm timing',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: widget.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              AppSizes.gapH4,
              Text(
                allowed == true
                    ? 'On — session and eye-break reminders trigger on time.'
                    : 'Optional on Android 12+. Without this permission, reminders may be delayed in battery-saving mode.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: widget.textMuted),
              ),
            ],
          ),
        ),
        if (allowed == false) ...[
          AppSizes.gapW12,
          TextButton(onPressed: _openSettings, child: const Text('Allow')),
        ],
      ],
    );
  }
}
