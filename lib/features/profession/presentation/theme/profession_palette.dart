import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/theme/app_colors.dart';

@immutable
class ProfessionPalette {
  const ProfessionPalette({
    required this.heroGradient,
    required this.heroBorder,
    required this.emblemGradient,
    required this.emblemBorder,
    required this.accent,
    required this.eyebrow,
    required this.heroTitle,
    required this.heroSubtitle,
    required this.sectionTitle,
    required this.muted,
    required this.cardBackground,
    required this.selectedCardBackground,
    required this.cardBorder,
    required this.selectedCardBorder,
    required this.cardTitle,
    required this.cardSubtitle,
    required this.glyphBackground,
    required this.glyphBorder,
    required this.summaryBackground,
    required this.summaryBorder,
    required this.summaryText,
    required this.selectedText,
    required this.customBackground,
    required this.customBorder,
    required this.customText,
    required this.actionBorder,
    required this.actionShadow,
    required this.selectionAccent,
  });

  final LinearGradient heroGradient;
  final Color heroBorder;
  final LinearGradient emblemGradient;
  final Color emblemBorder;
  final Color accent;
  final Color eyebrow;
  final Color heroTitle;
  final Color heroSubtitle;
  final Color sectionTitle;
  final Color muted;
  final Color cardBackground;
  final Color selectedCardBackground;
  final Color cardBorder;
  final Color selectedCardBorder;
  final Color cardTitle;
  final Color cardSubtitle;
  final Color glyphBackground;
  final Color glyphBorder;
  final Color summaryBackground;
  final Color summaryBorder;
  final Color summaryText;
  final Color selectedText;
  final Color customBackground;
  final Color customBorder;
  final Color customText;
  final Color actionBorder;
  final Color actionShadow;
  final Color selectionAccent;
}

abstract final class ProfessionPalettes {
  static const Color selectionGlow = Color(0x18C7A46D);

  static const ProfessionPalette dark = ProfessionPalette(
    heroGradient: LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        Color(0xFF101114),
        AppColors.homeHeroDarkMiddle,
        Color(0xFF2A241A),
      ],
    ),
    heroBorder: Color(0xFF36363A),
    emblemGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF2A261E), Color(0xFF191A1B)],
    ),
    emblemBorder: Color(0xFF8B7046),
    accent: AppColors.professionSkillDarkIconColor,
    eyebrow: AppColors.professionOverviewHeroEyebrow,
    heroTitle: Color(0xFFF0E7D8),
    heroSubtitle: Color(0xFFC6B994),
    sectionTitle: Color(0xFFEDE8DF),
    muted: AppColors.professionSkillDarkMeta,
    cardBackground: AppColors.editorialCardDarkBackground,
    selectedCardBackground: Color(0xFF1F1D19),
    cardBorder: Color(0xFF2F3034),
    selectedCardBorder: AppColors.skillTreeNodeDarkActiveBorder,
    cardTitle: AppColors.professionSkillDarkTitle,
    cardSubtitle: AppColors.professionSkillDarkMeta,
    glyphBackground: AppColors.professionSkillDarkIconBackground,
    glyphBorder: AppColors.professionSkillDarkIconBorder,
    summaryBackground: Color(0xFF191A1C),
    summaryBorder: AppColors.foundationBannerBorderDark,
    summaryText: Color(0xFFAFA89C),
    selectedText: AppColors.professionSkillDarkValue,
    customBackground: AppColors.foundationAddDarkBackground,
    customBorder: Color(0xFF63533A),
    customText: AppColors.businessMoneyDark,
    actionBorder: Color(0xFFE4C98E),
    actionShadow: Color(0x55000000),
    selectionAccent: AppColors.professionOverviewHeroEyebrow,
  );

  static const ProfessionPalette light = ProfessionPalette(
    // The picker Hero intentionally remains cinematic in both app themes.
    heroGradient: LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [Color(0xFF464038), Color(0xFF5C5143), Color(0xFF756044)],
    ),
    heroBorder: Color(0xFF9C8660),
    emblemGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF2A261E), Color(0xFF191A1B)],
    ),
    emblemBorder: Color(0xFF8B7046),
    accent: AppColors.professionSkillDarkIconColor,
    eyebrow: AppColors.professionOverviewHeroEyebrow,
    heroTitle: Color(0xFFF0E7D8),
    heroSubtitle: Color(0xFFC6B994),
    sectionTitle: Color(0xFF30291F),
    muted: Color(0xFF80776B),
    cardBackground: AppColors.editorialCardLightBackground,
    selectedCardBackground: Color(0xFFF1E9DC),
    cardBorder: AppColors.editorialCardLightBorder,
    selectedCardBorder: Color(0xFFB98A43),
    cardTitle: AppColors.professionSkillLightTitle,
    cardSubtitle: Color(0xFF80776B),
    glyphBackground: AppColors.professionSkillLightIconBackground,
    glyphBorder: AppColors.professionSkillLightIconBorder,
    summaryBackground: Color(0xFFF1E9DC),
    summaryBorder: Color(0xFFD8C9B4),
    summaryText: Color(0xFF655744),
    selectedText: AppColors.professionSkillLightValue,
    customBackground: Color(0xFFF7F1E7),
    customBorder: Color(0xFFCDBA9B),
    customText: AppColors.professionSkillLightValue,
    actionBorder: AppColors.businessMoneyDark,
    actionShadow: Color(0x1A40321D),
    selectionAccent: Color(0xFF8A6837),
  );
}
