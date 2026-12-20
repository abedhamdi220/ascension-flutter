import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.primary,
    required this.gold,
    required this.goldGradient,
    required this.onPrimary,
    required this.onSurface,
    required this.muted,
    required this.outline,
    required this.track,
    required this.danger,
    required this.onDanger,
    required this.zoneDeepFocus,
    required this.zoneSustained,
    required this.zoneFragmented,
    required this.zonePopcorn,
    required this.zoneCritical,
  });

  final Color background;
  final Color surface;
  final Color primary;
  final Color gold;
  final LinearGradient goldGradient;

  final Color onPrimary;
  final Color onSurface;
  final Color muted;
  final Color outline;

  final Color track;
  final Color danger;
  final Color onDanger;

  final Color zoneDeepFocus;
  final Color zoneSustained;
  final Color zoneFragmented;
  final Color zonePopcorn;
  final Color zoneCritical;

  Color zoneColor(AttentionZoneEnum zone) => switch (zone) {
    AttentionZoneEnum.deepFocus => zoneDeepFocus,
    AttentionZoneEnum.sustained => zoneSustained,
    AttentionZoneEnum.fragmented => zoneFragmented,
    AttentionZoneEnum.popcorn => zonePopcorn,
    AttentionZoneEnum.critical => zoneCritical,
  };

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? primary,
    Color? gold,
    LinearGradient? goldGradient,
    Color? onPrimary,
    Color? onSurface,
    Color? muted,
    Color? outline,
    Color? track,
    Color? danger,
    Color? onDanger,
    Color? zoneDeepFocus,
    Color? zoneSustained,
    Color? zoneFragmented,
    Color? zonePopcorn,
    Color? zoneCritical,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      primary: primary ?? this.primary,
      gold: gold ?? this.gold,
      goldGradient: goldGradient ?? this.goldGradient,
      onPrimary: onPrimary ?? this.onPrimary,
      onSurface: onSurface ?? this.onSurface,
      muted: muted ?? this.muted,
      outline: outline ?? this.outline,
      track: track ?? this.track,
      danger: danger ?? this.danger,
      onDanger: onDanger ?? this.onDanger,
      zoneDeepFocus: zoneDeepFocus ?? this.zoneDeepFocus,
      zoneSustained: zoneSustained ?? this.zoneSustained,
      zoneFragmented: zoneFragmented ?? this.zoneFragmented,
      zonePopcorn: zonePopcorn ?? this.zonePopcorn,
      zoneCritical: zoneCritical ?? this.zoneCritical,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return t < 0.5 ? this : other;
  }
}

@immutable
class AppProfessionPalette {
  const AppProfessionPalette({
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

abstract final class AppColors {
  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);

  // Centralized exact-value tokens migrated from existing screens.
  static const Color color00000000 = Color(0x00000000);
  static const Color color00C4A16A = Color(0x00c4a16a);
  static const Color color08000000 = Color(0x08000000);
  static const Color color08070A0D = Color(0x08070a0d);
  static const Color color16070A0D = Color(0x16070a0d);
  static const Color color18C4A16A = Color(0x18c4a16a);
  static const Color color1AC69A4E = Color(0x1ac69a4e);
  static const Color color22000000 = Color(0x22000000);
  static const Color color22090A0B = Color(0x22090a0b);
  static const Color color30070A0D = Color(0x30070a0d);
  static const Color color44D4AF70 = Color(0x44d4af70);
  static const Color color50070A0D = Color(0x50070a0d);
  static const Color color55C69A4E = Color(0x55c69a4e);
  static const Color color66000000 = Color(0x66000000);
  static const Color color66D4AF70 = Color(0x66d4af70);
  static const Color color70090A0B = Color(0x70090a0b);
  static const Color colorAA000000 = Color(0xaa000000);
  static const Color colorE608090B = Color(0xe608090b);
  static const Color colorFF08090B = Color(0xff08090b);
  static const Color colorFF0B0C0E = Color(0xff0b0c0e);
  static const Color colorFF101114 = Color(0xff101114);
  static const Color colorFF101216 = Color(0xff101216);
  static const Color colorFF18191C = Color(0xff18191c);
  static const Color colorFF1A1A1A = Color(0xff1a1a1a);
  static const Color colorFF1D1E22 = Color(0xff1d1e22);
  static const Color colorFF1E88E5 = Color(0xff1e88e5);
  static const Color colorFF1F1F1F = Color(0xff1f1f1f);
  static const Color colorFF201A0E = Color(0xff201a0e);
  static const Color colorFF23262D = Color(0xff23262d);
  static const Color colorFF39332A = Color(0xff39332a);
  static const Color colorFF3C3325 = Color(0xff3c3325);
  static const Color colorFF3FA34D = Color(0xff3fa34d);
  static const Color colorFF4CAF50 = Color(0xff4caf50);
  static const Color colorFF8A6837 = Color(0xff8a6837);
  static const Color colorFF8E24AA = Color(0xff8e24aa);
  static const Color colorFF9EA2AA = Color(0xff9ea2aa);
  static const Color colorFFA98B59 = Color(0xffa98b59);
  static const Color colorFFB08B52 = Color(0xffb08b52);
  static const Color colorFFB8AA8D = Color(0xffb8aa8d);
  static const Color colorFFB98741 = Color(0xffb98741);
  static const Color colorFFC39B5C = Color(0xffc39b5c);
  static const Color colorFFD2C5A9 = Color(0xffd2c5a9);
  static const Color colorFFD4AF70 = Color(0xffd4af70);
  static const Color colorFFDCD5C9 = Color(0xffdcd5c9);
  static const Color colorFFDED3C0 = Color(0xffded3c0);
  static const Color colorFFE2C27D = Color(0xffe2c27d);
  static const Color colorFFE53935 = Color(0xffe53935);
  static const Color colorFFE6DED2 = Color(0xffe6ded2);
  static const Color colorFFE8D5AD = Color(0xffe8d5ad);
  static const Color colorFFF0E8DA = Color(0xfff0e8da);
  static const Color colorFFF2ECE2 = Color(0xfff2ece2);
  static const Color colorFFF3F1EC = Color(0xfff3f1ec);
  static const Color colorFFF5A623 = Color(0xfff5a623);
  static const Color colorFFF6C930 = Color(0xfff6c930);
  static const Color colorFFF6F0E6 = Color(0xfff6f0e6);
  static const Color colorFFF7F3EC = Color(0xfff7f3ec);
  static const Color colorFFFB8C00 = Color(0xfffb8c00);
  static const Color appBarDarkBorderHighlight = Color(0x08FFFFFF);
  static const Color chessPieceShadow = Color(0x99000000);
  static const Color chessPieceGoldHighlight = Color(0x73D6A94B);
  static const Color skillSessionScrim = Color(0x4D000000);
  static const Color professionSelectionGlow = Color(0x18C7A46D);
  static const Color planDarkBorder = Color(0xFF2C2D34);
  static const Color planHeroDarkOverlayEnd = Color(0xFF20180B);
  static const Color planTaskDarkSurface = Color(0xFF242326);
  static const Color planTaskLightSurface = Color(0xFFEAE2D0);
  static const Color planTaskDarkBorder = Color(0xFF393229);
  static const Color planTaskLightBorder = Color(0xFFD8CDBB);
  static const Color planTaskDarkMuted = Color(0xFFAAA08E);
  static const Color planTaskLightMuted = Color(0xFF786F61);
  static const Color splashShadow = Color(0x77000000);
  static const Color splashAccent = Color(0xFFB8955B);

  static const Color navigationDarkBackground = Color(0xF2101114);
  static const Color navigationDarkBorder = Color(0xFF2E2F33);
  static const Color navigationDarkInactive = Color(0xFF827D75);
  static const Color navigationDarkActive = Color(0xFFD1B078);
  static const Color navigationLightBackground = Color(0xF2F8F4ED);
  static const Color navigationLightBorder = Color(0xFFD9D0C3);
  static const Color navigationLightInactive = Color(0xFF847B6F);
  static const Color navigationLightActive = Color(0xFF8D6734);

  static const Color homeHeroDarkStart = Color(0xFF0F1012);
  static const Color homeHeroDarkMiddle = Color(0xFF1B1B1C);
  static const Color homeHeroDarkEnd = Color(0xFF282319);
  static const Color homeHeroLightStart = Color(0xFF34302A);
  static const Color homeHeroLightMiddle = Color(0xFF514638);
  static const Color homeHeroLightEnd = Color(0xFF6D5735);
  static const Color homeHeroDarkBorder = Color(0xFF474033);
  static const Color homeHeroLightBorder = Color(0xFF796445);
  static const Color homeHeroTitle = Color(0xFFF5EFE4);
  static const Color homeHeroName = Color(0xFFC5BBA9);
  static const Color homeHeroXp = Color(0xFFD5C5A4);
  static const Color homeHeroPillBackground = Color(0xFF29251E);
  static const Color homeHeroPillBorder = Color(0xFF75603E);
  static const Color homeHeroPillText = Color(0xFFE4C890);
  static const Color homeHeroProgressTrack = Color(0x24FFFFFF);
  static const Color homeHeroProgressStart = Color(0xFFF5DB8A);
  static const Color homeHeroProgressEnd = Color(0xFFB8892B);


  static const Color editorialCardDarkBackground = Color(0xFF17181B);
  static const Color editorialCardDarkBorder = Color(0xFF2C2D31);
  static const Color editorialCardLightBackground = Color(0xFFFBF8F2);
  static const Color editorialCardLightBorder = Color(0xFFDED6CA);

  static const Color businessVisualDarkStart = Color(0xFF17191B);
  static const Color businessVisualDarkEnd = Color(0xFF1E201F);
  static const Color businessVisualDarkBorder = Color(0xFF34363A);
  static const Color businessVisualLightStart = Color(0xFF35332D);
  static const Color businessVisualLightEnd = Color(0xFF4B4336);
  static const Color businessVisualLightBorder = Color(0xFF8D7856);
  static const Color businessVisualTitle = Color(0xFFF1EBDF);
  static const Color businessVisualEyebrow = Color(0xFFB99A67);
  static const Color businessVisualSubtitle = Color(0xFF999388);
  static const Color businessVisualGrid = Color(0x1AFFFFFF);
  static const Color businessVisualChartLine = Color(0xFFE2BD70);
  static const Color businessVisualChartBars = Color(0xFFB9934E);
  static const Color businessVisualChartPoint = Color(0xFFF4D78E);
  static const Color businessVisualChartPointBorder = Color(0xFF211B10);
  static const Color businessVisualFooter = Color(0xFF908A80);

  // Business-only financial and action tokens from the V11.4 reference.
  static const Color businessMoneyDark = Color(0xFFC5A36D);
  static const Color businessMoneyLight = Color(0xFF936D38);
  static const Color businessCtaDarkStart = Color(0xFFD1B078);
  static const Color businessCtaDarkEnd = Color(0xFFA9844C);
  static const Color businessCtaLightStart = Color(0xFFC9A24B);
  static const Color businessCtaLightEnd = Color(0xFF9C7A2A);
  static const Color businessCtaDarkBorder = Color(0xFFD7B77D);
  static const Color businessCtaLightBorder = Color(0xFF9C7A2A);
  static const Color businessProgressDarkTrack = Color(0xFF303136);
  static const Color businessProgressLightTrack = Color(0xFFE4DAC6);
  static const Color businessProgressStart = Color(0xFF927145);
  static const Color businessProgressEnd = Color(0xFFD1B277);

  static const Color foundationIntroAccentDark = Color(0xFFB99A67);
  static const Color foundationIntroAccentLight = Color(0xFFB99A67);
  static const Color foundationIntroTitleDark = Color(0xFFEFE4D0);
  static const Color foundationIntroTitleLight = Color(0xFF30291F);
  static const Color foundationIntroMetaDark = Color(0xFF928D84);
  static const Color foundationIntroMetaLight = Color(0xFF7C7160);
  static const Color foundationSectionTitleDark = Color(0xFFEEE9DF);
  static const Color foundationSectionTitleLight = Color(0xFF332E27);

  static const Color foundationBannerBorderDark = Color(0xFF34353A);
  static const Color foundationBannerBorderLight = Color(0xFFD1C5B4);
  static const Color foundationBannerOverlayStart = Color(0xEF08090B);
  static const Color foundationBannerOverlayMiddle = Color(0xB80B0C0D);
  static const Color foundationBannerOverlayEnd = Color(0x080B0C0D);
  static const Color foundationBannerLightOverlayStart = Color(0xE8171613);
  static const Color foundationBannerLightOverlayMiddle = Color(0xA0171613);
  static const Color foundationBannerLightOverlayEnd = Color(0x05171613);
  static const Color foundationBannerEyebrow = Color(0xFFD2B47D);
  static const Color foundationBannerTitle = Color(0xFFF4EFE5);
  static const Color foundationBannerSubtitle = Color(0xFFC2B8A7);

  static const Color foundationSummaryDarkStart = Color(0xFF111316);
  static const Color foundationSummaryDarkMiddle = Color(0xFF1A1A1C);
  static const Color foundationSummaryDarkEnd = Color(0xFF282219);
  static const Color foundationSummaryDarkBorder = Color(0xFF3B3A35);
  static const Color foundationSummaryDarkMarkBackground = Color(0xFF24251F);
  static const Color foundationSummaryDarkMarkBorder = Color(0xFF665638);
  static const Color foundationSummaryDarkMarkColor = Color(0xFFD7B779);
  static const Color foundationSummaryDarkEyebrow = Color(0xFFB99A67);
  static const Color foundationSummaryDarkLevel = Color(0xFFE6D5B3);
  static const Color foundationSummaryDarkProgressText = Color(0xFFDCCB9E);
  static const Color foundationSummaryProgressTrack = Color(0x24FFFFFF);
  static const Color foundationSummaryProgressStart = Color(0xFFB8892B);
  static const Color foundationSummaryProgressEnd = Color(0xFFF1D889);

  static const Color foundationSummaryLightStart = Color(0xFF38342D);
  static const Color foundationSummaryLightMiddle = Color(0xFF514638);
  static const Color foundationSummaryLightEnd = Color(0xFF6A5738);
  static const Color foundationSummaryLightBorder = Color(0xFF88724E);
  static const Color foundationSummaryLightMarkBackground = Color(0xFF504536);
  static const Color foundationSummaryLightMarkBorder = Color(0xFF9B8052);
  static const Color foundationSummaryLightMarkColor = Color(0xFFE8D09E);
  static const Color foundationSummaryLightEyebrow = Color(0xFFE5CC97);
  static const Color foundationSummaryLightLevel = Color(0xFFF0DCA9);
  static const Color foundationSummaryLightProgressText = Color(0xFFDCCB9E);

  static const Color foundationSkillDarkBackground = Color(0xFF17181B);
  static const Color foundationSkillDarkBorder = Color(0xFF2E2F33);
  static const Color foundationSkillDarkTitle = Color(0xFFEDE8DF);
  static const Color foundationSkillDarkMeta = Color(0xFF8E897F);
  static const Color foundationSkillDarkPoints = Color(0xFFCDAF78);
  static const Color foundationSkillDarkIconBackground = Color(0xFF24251F);
  static const Color foundationSkillDarkIconBorder = Color(0xFF514735);
  static const Color foundationSkillDarkIcon = Color(0xFFC9A86D);
  static const Color foundationSkillDarkTrack = Color(0xFF303136);
  static const Color foundationSkillDarkProgressStart = Color(0xFF927145);
  static const Color foundationSkillDarkProgressEnd = Color(0xFFD1B277);

  static const Color foundationSkillLightBackground = Color(0xFFFBF8F2);
  static const Color foundationSkillLightBorder = Color(0xFFDED6CA);
  static const Color foundationSkillLightTitle = Color(0xFF332D25);
  static const Color foundationSkillLightMeta = Color(0xFF80776B);
  static const Color foundationSkillLightPoints = Color(0xFFC69A4E);
  static const Color foundationSkillLightIconBackground = Color(0xFFF0E9DD);
  static const Color foundationSkillLightIconBorder = Color(0xFFD7C9B6);
  static const Color foundationSkillLightIcon = Color(0xFF8F6C3B);
  static const Color foundationSkillLightTrack = Color(0xFFDED7CB);
  static const Color foundationSkillLightProgressStart = Color(0xFF9A7441);
  static const Color foundationSkillLightProgressEnd = Color(0xFFC6A36B);

  // Skills Active Session – fixed V11.4 editorial dark treatment.
  static const Color skillSessionCardBackground = Color(0xFF17181B);
  static const Color skillSessionCardBorder = Color(0xFF2C2D31);
  static const Color skillSessionRingProgress = Color(0xFFD4AF37);
  static const Color skillSessionRingTrack = Color(0xFF34353A);
  static const Color skillSessionRingCenter = Color(0xFF191A1D);
  static const Color skillSessionRingBorder = Color(0xFF80643B);
  static const Color eyeBreakRingProgressLight = Color(0xFFAA8249);
  static const Color eyeBreakRingTrackLight = Color(0xFFDED7CB);
  static const Color eyeBreakRingCenterLight = Color(0xFFFBF8F2);
  static const Color eyeBreakRingBorderLight = Color(0xFFA58757);
  static const Color skillSessionProgressTrack = Color(0xFF303136);
  static const Color skillSessionProgressStart = Color(0xFF927145);
  static const Color skillSessionProgressEnd = Color(0xFFD1B277);
  static const Color skillSessionText = Color(0xFFEEE9DF);
  static const Color skillSessionMuted = Color(0xFF969188);
  static const Color skillSessionMetricValue = Color(0xFFC5A36D);
  static const Color skillSessionPauseBackground = Color(0xFF17181B);
  static const Color skillSessionPauseBorder = Color(0xFF51432F);
  static const Color skillSessionPauseText = Color(0xFFC7A873);
  static const Color skillSessionEndStart = Color(0xFFD1B078);
  static const Color skillSessionEndEnd = Color(0xFFA9844C);
  static const Color skillSessionEndBorder = Color(0xFFD7B77D);
  static const Color skillSessionEndText = Color(0xFF17130D);

  static const Color skillDetailHeroBackground = Color(0xFF17191B);
  static const Color skillDetailHeroBorder = Color(0xFF33343A);
  static const Color skillDetailHeroText = Color(0xFFF0ECE4);
  static const Color skillDetailEyebrow = Color(0xFFB99A67);
  static const Color skillDetailSubtitle = Color(0xFF928D84);
  static const Color skillDetailMedalBackground = Color(0xFF24231F);
  static const Color skillDetailMedalBorder = Color(0xFF5B4A31);
  static const Color skillDetailMedalIcon = Color(0xFFD0AE71);
  static const Color skillDetailRingDark = Color(0xFFD4AF37);
  static const Color skillDetailRingDarkTrack = Color(0xFF51472F);
  static const Color skillDetailRingDarkCenter = Color(0xFF18191D);
  static const Color skillDetailRingDarkBorder = Color(0xFF80643B);
  static const Color skillDetailRingDarkText = Color(0xFFF4D987);
  static const Color skillDetailRingLight = Color(0xFFAA8249);
  static const Color skillDetailRingLightTrack = Color(0xFFDED7CB);
  static const Color skillDetailRingLightCenter = Color(0xFFFBF8F2);
  static const Color skillDetailRingLightText = Color(0xFF332D24);
  static const Color skillDetailPanelDark = Color(0xFF17181B);
  static const Color skillDetailPanelDarkBorder = Color(0xFF303136);
  static const Color skillDetailPanelLight = Color(0xFFFBF7EF);
  static const Color skillDetailPanelLightBorder = Color(0xFFD9CCB8);
  static const Color skillDetailPillDark = Color(0xFF202226);
  static const Color skillDetailPillDarkBorder = Color(0xFF37393E);
  static const Color skillDetailPillDarkText = Color(0xFFBEB7AB);
  static const Color skillDetailPillLight = Color(0xFFF1E7D6);
  static const Color skillDetailPillLightBorder = Color(0xFFD7C6A9);
  static const Color skillDetailPillLightText = Color(0xFF574A37);
  static const Color skillDetailHistoryDark = Color(0xFF17181B);
  static const Color skillDetailHistoryDarkBorder = Color(0xFF2E2F33);
  static const Color skillDetailHistoryLight = Color(0xFFFBF7EF);
  static const Color skillDetailHistoryLightBorder = Color(0xFFD9CCB8);
  static const Color skillDetailHistoryGoldDark = Color(0xFFE0BC70);
  static const Color skillDetailHistoryGoldLight = Color(0xFF936D38);
  static const Color skillDetailHistoryTitleDark = Color(0xFFF0ECE4);
  static const Color skillDetailHistoryTitleLight = Color(0xFF332E27);
  static const Color skillDetailActionDarkStart = Color(0xFFE0BE73);
  static const Color skillDetailActionDarkEnd = Color(0xFFA77B37);
  static const Color skillDetailActionDarkBorder = Color(0xFFE9CE8D);
  static const Color skillDetailActionDarkText = Color(0xFF21190D);
  static const Color skillDetailActionLightStart = Color(0xFFD5B983);
  static const Color skillDetailActionLightEnd = Color(0xFFB58C52);
  static const Color skillDetailActionLightBorder = Color(0xFFC5A36D);
  static const Color skillDetailActionLightText = Color(0xFF241B0F);

  static const Color foundationAddDarkBackground = Color(0xFF17191A);
  static const Color foundationAddDarkBorder = Color(0xFF63533A);
  static const Color foundationAddDarkText = Color(0xFFC5A36D);
  static const Color foundationAddLightBackground = Color(0xFFF7F1E7);
  static const Color foundationAddLightBorder = Color(0xFFCDBA9B);
  static const Color foundationAddLightText = Color(0xFF8C693A);

  static const Color homeFocusDarkStart = Color(0xFF151B19);
  static const Color homeFocusDarkEnd = Color(0xFF171A19);
  static const Color homeFocusDarkBorder = Color(0xFF315746);
  static const Color homeFocusDarkLabel = Color(0xFF76C79C);
  static const Color homeFocusDarkScore = Color(0xFF70C99B);
  static const Color homeFocusDarkButton = Color(0xFF26332D);
  static const Color homeFocusDarkButtonBorder = Color(0xFF3A6651);
  static const Color homeFocusDarkButtonText = Color(0xFF9CD6B7);
  static const Color homeFocusDarkOutlineText = Color(0xFF8FD3AC);
  static const Color homeFocusLightBackground = Color(0xFFE7EFE8);
  static const Color homeFocusLightBorder = Color(0xFFBDD3C2);
  static const Color homeFocusLightTitle = Color(0xFF284A38);
  static const Color homeFocusLightLabel = Color(0xFF397B59);
  static const Color homeFocusLightScore = Color(0xFF287C55);
  static const Color homeFocusLightButton = Color(0xFFD9E9DD);
  static const Color homeFocusLightButtonBorder = Color(0xFFA9C9B3);
  static const Color homeFocusLightButtonText = Color(0xFF286344);
  static const Color homeFocusLightOutlineButton = Color(0xFFF2F7F3);
  static const Color homePlanAccent = Color(0xFFB07CE8);
  static const Color homeStatsDarkBackground = Color(0xFF151619);
  static const Color homeStatsDarkBorder = Color(0xFF2E2F33);
  static const Color homeStatsDarkRingTrack = Color(0xFF34353A);
  static const Color homeStatsDarkRingCenter = Color(0xFF191A1D);
  static const Color homeStatsLightBackground = Color(0xFFFBF8F2);
  static const Color homeStatsLightBorder = Color(0xFFDED6CA);
  static const Color homeStatsLightRing = Color(0xFFAA8249);
  static const Color homeStatsLightRingTrack = Color(0xFFDED7CB);


  static const Color focusPanelDarkBackground = Color(0xFF17181B);
  static const Color focusPanelDarkBorder = Color(0xFF2C2D31);
  static const Color focusPanelDarkForeground = Color(0xFFEEEAE2);
  static const Color focusPanelLightBackground = Color(0xFFFBF8F2);
  static const Color focusPanelLightBorder = Color(0xFFDED6CA);
  static const Color focusPanelLightForeground = Color(0xFF2E2922);
  static const Color focusMutedDark = Color(0xFF969188);
  static const Color focusMutedLight = Color(0xFF7F776B);
  static const Color focusDangerDark = Color(0xFFD36B61);
  static const Color focusDangerLight = Color(0xFFB5473A);
  static const Color focusAccentDark = Color(0xFFC5A36D);
  static const Color focusAccentLight = Color(0xFF936D38);
  static const Color focusSpendRingProgressDark = Color(0xFFD4AF37);
  static const Color focusSpendRingBorderDark = Color(0xFF80643B);
  static const Color focusSpendRingBorderLight = Color(0xFFA58757);
  static const Color focusSpendMarkerDark = Color(0xFFF1E9DC);
  static const Color focusSpendMarkerLight = Color(0xFF332D24);

  static const LinearGradient focusButtonDarkGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFD1B078), Color(0xFFA9844C)],
  );
  static const LinearGradient focusButtonLightGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFD5B983), Color(0xFFB58C52)],
  );
  static const Color focusButtonDarkBorder = Color(0xFFD7B77D);
  static const Color focusButtonLightBorder = Color(0xFFC5A36D);
  static const Color focusButtonDarkText = Color(0xFF17130D);
  static const Color focusButtonLightText = Color(0xFF241B0F);
  static const Color focusButtonDarkShadow = Color(0x44000000);
  static const Color focusButtonLightShadow = Color(0x0B40321D);
  static const Color focusButtonDarkSecondaryBackground = Color(0xFF17181B);
  static const Color focusButtonLightSecondaryBackground = Color(0xFFF9F5EE);
  static const Color focusButtonDarkSecondaryBorder = Color(0xFF51432F);
  static const Color focusButtonLightSecondaryBorder = Color(0xFFC5A36D);
  static const Color focusButtonDarkSecondaryText = Color(0xFFC7A873);
  static const Color focusButtonLightSecondaryText = Color(0xFF8B693B);

  static const Color darkChipBackground = Color(0xFF222328);
  static const Color darkChipBorder = Color(0xFF37383D);
  static const Color darkChipSelectedBackground = Color(0xFF332B1D);
  static const Color darkChipSelectedBorder = Color(0xFF866B42);
  static const Color darkChipSelectedText = Color(0xFFE5C88F);
  static const Color darkChipText = Color(0xFFBDB7AC);
  static const Color lightChipBackground = Color(0xFFEEE8DE);
  static const Color lightChipBorder = Color(0xFFDDD3C5);
  static const Color lightChipSelectedBackground = Color(0xFFE7D7B9);
  static const Color lightChipSelectedBorder = Color(0xFFC5A36D);
  static const Color lightChipSelectedText = Color(0xFF4E3A1D);
  static const Color lightChipText = Color(0xFF5F5548);

  static const Color darkInputFill = Color(0xFF121316);
  static const Color darkInputBorder = Color(0xFF34353A);
  static const Color lightInputFill = Color(0xFFF9F5EE);
  static const Color lightInputBorder = Color(0xFFD9D0C3);
  static const Color darkOutlineButtonBackground = Color(0xFF17181B);
  static const Color darkOutlineButtonBorder = Color(0xFF51432F);
  static const Color darkOutlineButtonText = Color(0xFFC7A873);
  static const Color lightOutlineButtonBackground = Color(0xFFF9F5EE);
  static const Color lightOutlineButtonBorder = Color(0xFFC5A36D);
  static const Color lightOutlineButtonText = Color(0xFF8B693B);

  static const Color focusSpendRingCenterDark = Color(0xFF191A1D);
  static const Color focusSpendRingCenterLight = Color(0xFFFBF8F2);
  static const Color focusSpendRingTrackDark = Color(0xFF34353A);
  static const Color focusSpendRingTrackLight = Color(0xFFDED7CB);
  static const Color focusSpendRingProgressLight = Color(0xFFAA8249);

  static const Color focusSchulteHeaderDarkBorder = Color(0x08FFFFFF);
  static const Color focusSchulteHeaderDarkForeground = Color(0xFFF0ECE4);
  static const Color focusSchulteHeaderLightForeground = Color(0xFF2E2922);
  static const Color focusSchulteHeaderLightBorder = Color(0xFFD9D0C3);
  static const Color focusSchulteHeaderArrow = Color(0xFFC7A46D);
  static const Color focusSchulteCellDarkBackground = Color(0xFF18191D);
  static const Color focusSchulteCellDarkBorder = Color(0xFF303137);
  static const Color focusSchulteCellDarkForeground = Color(0xFFE8E2D8);
  static const Color focusSchulteCellDarkActive = Color(0xFFC4A16A);
  static const Color focusSchulteCellDarkActiveHalo = Color(0x1DC4A16A);
  static const Color focusSchulteCellLightBackground = Color(0xFFFBF8F2);
  static const Color focusSchulteCellLightBorder = Color(0xFFD9D0C3);
  static const Color focusSchulteCellLightForeground = Color(0xFF40382D);
  static const Color focusSchulteCellLightActive = Color(0xFFB98A43);
  static const Color focusSchulteCellLightActiveHalo = Color(0x20B98A43);
  static const Color focusSchulteStatDarkForeground = Color(0xFFEEEAE2);
  static const Color focusSchulteStatLightForeground = Color(0xFF2E2922);
  static const Color focusSchulteStatDarkHighlight = Color(0xFFC4A16A);
  static const Color focusSchulteStatLightHighlight = Color(0xFFB98A43);
  static const Color focusSchulteStatDarkAccent = Color(0xFFC5A36D);
  static const Color focusSchulteStatLightAccent = Color(0xFF936D38);
  static const Color focusSchulteStatDarkShadow = Color(0x33000000);
  static const Color focusSchulteStatLightShadow = Color(0x0B40321D);


  static final AppPalette onboardingLight = light.copyWith(
    background: const Color(0xFFF3EDE2),
    surface: const Color(0xFFFBF8F2),
    primary: const Color(0xFF9B7338),
    gold: const Color(0xFF966C2D),
    goldGradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFD5B983), Color(0xFFB58C52)],
    ),
    onPrimary: const Color(0xFF241B0F),
    onSurface: const Color(0xFF302A21),
    muted: const Color(0xFF7A7061),
    outline: const Color(0xFFD9D0C3),
    track: const Color(0xFFDED7CB),
  );

  static final AppPalette onboardingDark = dark.copyWith(
    background: const Color(0xFF101114),
    surface: const Color(0xFF17181B),
    primary: const Color(0xFFB8955B),
    gold: const Color(0xFFC5A36D),
    goldGradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFD1B078), Color(0xFFA9844C)],
    ),
    onPrimary: const Color(0xFF17130D),
    onSurface: const Color(0xFFEEEAE2),
    muted: const Color(0xFF969188),
    outline: const Color(0xFF2C2D31),
    track: const Color(0xFF393A3F),
    zoneDeepFocus: const Color(0xFF55B58A),
  );

  static const Color onboardingLightInputFill = Color(0xFFF9F5EE);
  static const Color onboardingDarkInputFill = Color(0xFF121316);
  static const Color onboardingLightInputOutline = Color(0xFFD9D0C3);
  static const Color onboardingDarkInputOutline = Color(0xFF34353A);
  static const LinearGradient onboardingLightBackgroundGradient =
      LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF4EFE6), Color(0xFFE9E2D7)],
      );

  static const Color onboardingLightCycleSelectedBackground =
      Color(0xFFE7D7B9);
  static const Color onboardingDarkCycleSelectedBackground =
      Color(0xFF332B1D);
  static const Color onboardingLightCycleBackground = Color(0xFFEEE8DE);
  static const Color onboardingDarkCycleBackground = Color(0xFF222328);
  static const Color onboardingLightCycleSelectedBorder = Color(0xFFC5A36D);
  static const Color onboardingDarkCycleSelectedBorder = Color(0xFF866B42);
  static const Color onboardingLightCycleBorder = Color(0xFFDDD3C5);
  static const Color onboardingDarkCycleBorder = Color(0xFF37383D);
  static const Color onboardingLightCycleSelectedForeground =
      Color(0xFF4E3A1D);
  static const Color onboardingDarkCycleSelectedForeground =
      Color(0xFFE5C88F);
  static const Color onboardingLightCycleForeground = Color(0xFF5F5548);
  static const Color onboardingDarkCycleForeground = Color(0xFFBDB7AC);


  static const Color skillDetailXpText = Color(0xFFD5C5A4);
  static const Color lightPageBackgroundStart = Color(0xFFF4EFE6);
  static const Color lightPageBackgroundEnd = Color(0xFFE9E2D7);
  static const Color foundationSummaryOverlay = Color(0x6608090B);

  static const Color professionOverviewHeroDarkTitle = Color(0xFFF0E7D8);
  static const Color professionOverviewHeroLightTitle = Color(0xFF30291F);
  static const Color professionOverviewHeroDarkBorder = Color(0xFF36363A);
  static const Color professionOverviewHeroLightBorder = Color(0xFFCFC1AA);
  static const Color professionOverviewHeroLightBackground = Color(0xFFF3EDE2);
  static const LinearGradient professionOverviewHeroDarkGradient =
      LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF101114),
          Color(0xFF1B1B1C),
          Color(0xFF2A241A),
        ],
      );
  static const Color professionOverviewHeroIconBackground = Color(0xFF24251F);
  static const Color professionOverviewHeroIconBorder = Color(0xFF4D4637);
  static const Color professionOverviewHeroIconColor = Color(0xFFC9A56B);
  // Dark and light text variants preserve contrast on both hero surfaces.
  static const Color professionOverviewHeroEyebrow = Color(0xFFD8B66A);
  static const Color professionOverviewHeroLightEyebrow = Color(0xFF765B35);
  static const Color professionOverviewHeroSubtitle = Color(0xFFC6B994);
  static const Color professionOverviewHeroLightSubtitle = Color(0xFF6F6558);
  static const Color professionOverviewRingBorder = Color(0xFF514735);
  static const Color professionOverviewRingHalo = Color(0x20C9A56B);
  static const Color professionOverviewRingColor = Color(0xFFC9A56B);
  static const Color professionOverviewRingTrack = Color(0xFF303136);
  static const Color professionOverviewRingCenter = Color(0xFF191A1C);
  static const Color professionOverviewRingText = Color(0xFFE6D5B3);

  static const Color professionGroupDarkBackground = Color(0xFF17181B);
  static const Color professionGroupLightBackground = Color(0xFFFBF8F2);
  static const Color professionGroupDarkBorder = Color(0xFF2E2F33);
  static const Color professionGroupLightBorder = Color(0xFFDED6CA);
  static const Color professionGroupDarkTitle = Color(0xFFEDE8DF);
  static const Color professionGroupLightTitle = Color(0xFF332D25);
  static const Color professionGroupDarkMeta = Color(0xFF918B81);
  static const Color professionGroupLightMeta = Color(0xFF6F6558);

  static const Color professionSkillDarkBackground = Color(0xFF17181B);
  static const Color professionSkillLightBackground = Color(0xFFFBF8F2);
  static const Color professionSkillDarkBorder = Color(0xFF2E2F33);
  static const Color professionSkillLightBorder = Color(0xFFDED6CA);
  static const Color professionSkillDarkTitle = Color(0xFFECE7DE);
  static const Color professionSkillLightTitle = Color(0xFF332D25);
  static const Color professionSkillDarkMeta = Color(0xFF918B81);
  static const Color professionSkillLightMeta = Color(0xFF6F6558);
  static const Color professionSkillDarkValue = Color(0xFFD2B47C);
  static const Color professionSkillLightValue = Color(0xFF8C693A);
  static const Color professionSkillDarkIconBackground = Color(0xFF24251F);
  static const Color professionSkillLightIconBackground = Color(0xFFF0E9DD);
  static const Color professionSkillDarkIconBorder = Color(0xFF4D4637);
  static const Color professionSkillLightIconBorder = Color(0xFFD7C9B6);
  static const Color professionSkillDarkIconColor = Color(0xFFC9A56B);
  static const Color professionSkillLightIconColor = Color(0xFF8F6C3B);
  static const Color professionSkillDarkTrack = Color(0xFF303136);
  static const Color professionSkillLightTrack = Color(0xFFDED7CB);
  static const Color professionSkillProgressStart = Color(0xFF927145);
  static const Color professionSkillProgressEnd = Color(0xFFD1B277);

  static const Color skillTreeConnectorStart = Color(0xFF8F7043);
  static const Color skillTreeConnectorEnd = Color(0xFFD1B277);
  static const LinearGradient skillTreeHeroDarkGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF111316),
      Color(0xFF1A1A1C),
      Color(0xFF282219),
    ],
  );
  static const Color skillTreeHeroLightBackground = Color(0xFFFBF8F2);
  static const Color skillTreeHeroDarkBorder = Color(0xFF3B3A35);
  static const Color skillTreeHeroLightBorder = Color(0xFFD1C5B4);
  static const Color skillTreeHeroIconBackground = Color(0xFF24251F);
  static const Color skillTreeHeroIconBorder = Color(0xFF665638);
  static const Color skillTreeHeroIconColor = Color(0xFFD7B779);
  // Separate light-surface text keeps small labels legible in both themes.
  static const Color skillTreeHeroEyebrow = Color(0xFFB99A67);
  static const Color skillTreeHeroLightEyebrow = Color(0xFF765B35);
  static const Color skillTreeHeroDarkTitle = Color(0xFFE6D5B3);
  static const Color skillTreeHeroLightTitle = Color(0xFF332E27);
  static const Color skillTreeHeroSubtitle = Color(0xFFDCCB9E);
  static const Color skillTreeHeroLightSubtitle = Color(0xFF6F6558);
  static const Color skillTreeRingDarkBorder = Color(0xFF514735);
  static const Color skillTreeRingLightBorder = Color(0xFFD9CCB8);
  static const Color skillTreeRingDarkColor = Color(0xFFD4AF37);
  static const Color skillTreeRingLightColor = Color(0xFFAA8249);
  static const Color skillTreeRingDarkTrack = Color(0xFF51472F);
  static const Color skillTreeRingLightTrack = Color(0xFFDED7CB);
  static const Color skillTreeRingDarkCenter = Color(0xFF18191D);
  static const Color skillTreeRingLightCenter = Color(0xFFFBF8F2);
  static const Color skillTreeRingDarkText = Color(0xFFF4D987);
  static const Color skillTreeRingLightText = Color(0xFF332D24);
  static const Color skillTreeNodeDarkBackground = Color(0xFF17181B);
  static const Color skillTreeNodeDarkLockedBackground = Color(0xFF121316);
  static const Color skillTreeNodeLightBackground = Color(0xFFFBF8F2);
  static const Color skillTreeNodeDarkActiveBorder = Color(0xFFB8955B);
  static const Color skillTreeNodeDarkBorder = Color(0xFF303136);
  static const Color skillTreeNodeLightBorder = Color(0xFFDED6CA);
  static const Color skillTreeNodeIconBackground = Color(0xFF24251F);
  static const Color skillTreeNodeIconColor = Color(0xFFC9A56B);
  static const Color skillTreeNodeDarkTitle = Color(0xFFECE7DE);
  static const Color skillTreeNodeLightTitle = Color(0xFF332D25);
  static const Color skillTreeNodeDarkSubtitle = Color(0xFF918B81);
  static const Color skillTreeNodeLightSubtitle = Color(0xFF6F6558);

  static const AppProfessionPalette professionDark = AppProfessionPalette(
    heroGradient: LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        Color(0xFF101114),
        Color(0xFF1B1B1C),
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
    accent: Color(0xFFC9A56B),
    eyebrow: Color(0xFFD8B66A),
    heroTitle: Color(0xFFF0E7D8),
    heroSubtitle: Color(0xFFC6B994),
    sectionTitle: Color(0xFFEDE8DF),
    muted: Color(0xFF918B81),
    cardBackground: Color(0xFF17181B),
    selectedCardBackground: Color(0xFF1F1D19),
    cardBorder: Color(0xFF2F3034),
    selectedCardBorder: Color(0xFFB8955B),
    cardTitle: Color(0xFFECE7DE),
    cardSubtitle: Color(0xFF918B81),
    glyphBackground: Color(0xFF24251F),
    glyphBorder: Color(0xFF4D4637),
    summaryBackground: Color(0xFF191A1C),
    summaryBorder: Color(0xFF34353A),
    summaryText: Color(0xFFAFA89C),
    selectedText: Color(0xFFD2B47C),
    customBackground: Color(0xFF17191A),
    customBorder: Color(0xFF63533A),
    customText: Color(0xFFC5A36D),
    actionBorder: Color(0xFFE4C98E),
    actionShadow: Color(0x55000000),
    selectionAccent: Color(0xFFD8B66A),
  );

  static const AppProfessionPalette professionLight = AppProfessionPalette(
    // The picker Hero intentionally remains cinematic in both app themes.
    heroGradient: LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        Color(0xFF464038),
        Color(0xFF5C5143),
        Color(0xFF756044),
      ],
    ),
    heroBorder: Color(0xFF9C8660),
    emblemGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF2A261E), Color(0xFF191A1B)],
    ),
    emblemBorder: Color(0xFF8B7046),
    accent: Color(0xFFC9A56B),
    eyebrow: Color(0xFFD8B66A),
    heroTitle: Color(0xFFF0E7D8),
    heroSubtitle: Color(0xFFC6B994),
    sectionTitle: Color(0xFF30291F),
    muted: Color(0xFF80776B),
    cardBackground: Color(0xFFFBF8F2),
    selectedCardBackground: Color(0xFFF1E9DC),
    cardBorder: Color(0xFFDED6CA),
    selectedCardBorder: Color(0xFFB98A43),
    cardTitle: Color(0xFF332D25),
    cardSubtitle: Color(0xFF80776B),
    glyphBackground: Color(0xFFF0E9DD),
    glyphBorder: Color(0xFFD7C9B6),
    summaryBackground: Color(0xFFF1E9DC),
    summaryBorder: Color(0xFFD8C9B4),
    summaryText: Color(0xFF655744),
    selectedText: Color(0xFF8C693A),
    customBackground: Color(0xFFF7F1E7),
    customBorder: Color(0xFFCDBA9B),
    customText: Color(0xFF8C693A),
    actionBorder: Color(0xFFC5A36D),
    actionShadow: Color(0x1A40321D),
    selectionAccent: Color(0xFF8A6837),
  );

  static const AppPalette dark = AppPalette(
    background: Color(0xFF101114),
    surface: Color(0xFF1C1D22),
    primary: Color(0xFFD4AF37),
    gold: Color(0xFFD4AF37),
    goldGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFD4AF37), Color(0xFFA67C20)],
    ),
    onPrimary: Color(0xFF101114),
    onSurface: Color(0xFFFFFFFF),
    muted: Color(0xFFA39F94),
    outline: Color(0xFF2C2D34),
    track: Color(0xFF33343C),
    danger: Color(0xFFD9534F),
    onDanger: Color(0xFFFFFFFF),
    zoneDeepFocus: Color(0xFF36B879),
    zoneSustained: Color(0xFF6C9BF2),
    zoneFragmented: Color(0xFFE8943F),
    zonePopcorn: Color(0xFFD9534F),
    zoneCritical: Color(0xFF8E2B2B),
  );

  static const AppPalette light = AppPalette(
    background: Color(0xFFF6F1E7),
    surface: Color(0xFFFFFDF8),
    primary: Color(0xFF9C7A2A),
    gold: Color(0xFFB8892B),
    goldGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFC9A24B), Color(0xFF9C7A2A)],
    ),
    onPrimary: Color(0xFFFFFFFF),
    onSurface: Color(0xFF1C1A16),
    muted: Color(0xFF7A7365),
    outline: Color(0xFFE4DAC6),
    track: Color(0xFFE4DAC6),
    danger: Color(0xFFB5473A),
    onDanger: Color(0xFFFFFFFF),
    zoneDeepFocus: Color(0xFF1F9D7A),
    zoneSustained: Color(0xFF3F6FD1),
    zoneFragmented: Color(0xFFD9822B),
    zonePopcorn: Color(0xFFB5473A),
    zoneCritical: Color(0xFF7A2020),
  );

  static const Color strobeRed = Color(0xFFD9534F);
  static const Color strobeBlue = Color(0xFF6C9BF2);
  static const Color strobeGreen = Color(0xFF36B879);
  static const Color strobeYellow = Color(0xFFF2D14B);

  static const List<Color> strobeInks = [
    strobeRed,
    strobeBlue,
    strobeGreen,
    strobeYellow,
  ];
}
