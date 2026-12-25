import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/constants/foundation_skills.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/features/settings/presentation/controllers/settings_controller.dart';
import 'package:provider/provider.dart';

class SkillActivityBonusCard extends StatelessWidget {
  const SkillActivityBonusCard({
    required this.skillName,
    required this.activities,
    super.key,
  });

  final String skillName;
  final List<SkillBonusActivity> activities;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final settings = context.watch<SettingsController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? AppColors.focusSchulteStatDarkForeground
        : AppColors.skillTreeHeroLightTitle;
    final textMuted = isDark
        ? AppColors.focusMutedDark
        : AppColors.focusMutedLight;
    final iconAccent = isDark
        ? AppColors.foundationSkillDarkIcon
        : AppColors.professionSkillLightIconColor;
    final menuBg = context.palette.cardBackground;
    return AppCard(
      flat: true,
      backgroundColor: context.palette.cardBackground,
      borderColor: context.palette.cardBorder,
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
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(color: textPrimary, fontWeight: FontWeight.w600),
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
                  borderRadius: BorderRadius.circular(AppSizes.scale(12)),
                  elevation: 6,
                  menuMaxHeight: AppSizes.scale(260),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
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
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: textMuted),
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
                  children: [
                    Expanded(child: activityName),
                    bonusDropdown,
                  ],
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

class SkillBonusActivity {
  const SkillBonusActivity({required this.name, required this.key});
  final String name;
  final String key;
}

String presetSkillName(AppStrings strings, SkillModel skill) {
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

List<SkillBonusActivity> bonusActivitiesFor(
  AppStrings strings,
  SkillModel skill,
) {
  final activities = <SkillBonusActivity>[];
  if (skill.kind == SkillKindEnum.foundation && skill.isFixedFoundation) {
    for (final preset in FoundationSkills.all) {
      if (preset.systemKey != skill.systemKey) continue;
      activities.addAll(
        preset.activities.map(
          (activity) => SkillBonusActivity(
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
      (activity) => SkillBonusActivity(
        name: activity,
        key: SkillActivityKey.custom(skill.id, activity),
      ),
    ),
  );
  return activities;
}
