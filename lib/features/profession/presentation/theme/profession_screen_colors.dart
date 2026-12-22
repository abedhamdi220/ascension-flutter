import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/theme/app_colors.dart';

/// Colors used only by the Profession overview and characteristic UI.
/// Shared tokens remain in the Core theme palette.
abstract final class ProfessionScreenColors {
  static const Color professionOverviewHeroDarkTitle = Color(0xFFF0E7D8);

  static const Color professionOverviewHeroLightTitle = Color(0xFF30291F);

  static const Color professionOverviewHeroDarkBorder = Color(0xFF36363A);

  static const Color professionOverviewHeroLightBorder = Color(0xFFCFC1AA);

  static const Color professionOverviewHeroLightBackground = Color(0xFFF3EDE2);

  static const LinearGradient professionOverviewHeroDarkGradient =
      LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF101114), Color(0xFF1B1B1C), Color(0xFF2A241A)],
      );

  static const Color professionOverviewHeroIconBackground =
      AppColors.professionSkillDarkIconBackground;

  static const Color professionOverviewHeroIconBorder =
      AppColors.professionSkillDarkIconBorder;

  static const Color professionOverviewHeroIconColor =
      AppColors.professionSkillDarkIconColor;

  static const Color professionOverviewHeroLightEyebrow =
      AppColors.skillTreeHeroLightEyebrow;

  static const Color professionOverviewHeroSubtitle = Color(0xFFC6B994);

  static const Color professionOverviewHeroLightSubtitle =
      AppColors.professionSkillLightMeta;

  static const Color professionOverviewRingBorder =
      AppColors.skillTreeRingDarkBorder;

  static const Color professionOverviewRingHalo = Color(0x20C9A56B);

  static const Color professionOverviewRingColor =
      AppColors.professionSkillDarkIconColor;

  static const Color professionOverviewRingTrack =
      AppColors.professionSkillDarkTrack;

  static const Color professionOverviewRingCenter = Color(0xFF191A1C);

  static const Color professionOverviewRingText =
      AppColors.skillTreeHeroDarkTitle;

  static const Color professionGroupDarkBackground =
      AppColors.editorialCardDarkBackground;

  static const Color professionGroupLightBackground =
      AppColors.editorialCardLightBackground;

  static const Color professionGroupDarkBorder =
      AppColors.professionSkillDarkBorder;

  static const Color professionGroupLightBorder =
      AppColors.editorialCardLightBorder;

  static const Color professionGroupDarkTitle = Color(0xFFEDE8DF);

  static const Color professionGroupLightTitle =
      AppColors.professionSkillLightTitle;

  static const Color professionGroupDarkMeta =
      AppColors.professionSkillDarkMeta;

  static const Color professionGroupLightMeta =
      AppColors.professionSkillLightMeta;
}
