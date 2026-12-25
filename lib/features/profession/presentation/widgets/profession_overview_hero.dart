import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/features/profession/presentation/theme/profession_screen_colors.dart';

class ProfessionOverviewHero extends StatelessWidget {
  const ProfessionOverviewHero({
    required this.professionName,
    required this.presetKey,
    required this.level,
    required this.progress,
    required this.characteristicCount,
    required this.skillCount,
    super.key,
  });

  final String professionName;
  final String? presetKey;
  final int level;
  final double progress;
  final int characteristicCount;
  final int skillCount;

  String get _iconAsset => switch (presetKey) {
    'tour_guide' => AppAssets.iconProfessionCompass,
    'programmer' => AppAssets.iconProfessionCode,
    'designer' => AppAssets.iconProfessionPen,
    'entrepreneur' => AppAssets.iconProfessionBriefcase,
    'doctor' => AppAssets.iconProfessionMedical,
    'engineer' => AppAssets.iconProfessionRuler,
    _ => AppAssets.iconBusiness,
  };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final heroTitleColor = isDark
        ? ProfessionScreenColors.professionOverviewHeroDarkTitle
        : ProfessionScreenColors.professionOverviewHeroLightTitle;
    final heroBorder = isDark
        ? ProfessionScreenColors.professionOverviewHeroDarkBorder
        : ProfessionScreenColors.professionOverviewHeroLightBorder;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.s12,
        vertical: AppSizes.s10,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSizes.scale(15)),
        color: isDark
            ? null
            : ProfessionScreenColors.professionOverviewHeroLightBackground,
        gradient: isDark
            ? ProfessionScreenColors.professionOverviewHeroDarkGradient
            : null,
        border: Border.all(color: heroBorder),
      ),
      child: Row(
        children: [
          Container(
            width: AppSizes.scale(52),
            height: AppSizes.scale(52),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color:
                  ProfessionScreenColors.professionOverviewHeroIconBackground,
              borderRadius: BorderRadius.circular(AppSizes.scale(14)),
              border: Border.all(
                color: ProfessionScreenColors.professionOverviewHeroIconBorder,
              ),
            ),
            child: AppSvgIcon(
              _iconAsset,
              size: AppSizes.scale(22),
              color: ProfessionScreenColors.professionOverviewHeroIconColor,
            ),
          ),
          AppSizes.gapW10,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'PROFESSION · ${professionName.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: isDark
                        ? AppColors.professionOverviewHeroEyebrow
                        : ProfessionScreenColors
                              .professionOverviewHeroLightEyebrow,
                    fontSize: 8,
                    letterSpacing: 1.7,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                AppSizes.gapH4,
                Text(
                  'Professional Growth',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: heroTitleColor,
                    fontSize: 15,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                AppSizes.gapH4,
                Text(
                  '$characteristicCount characteristics · $skillCount skills',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: isDark
                        ? ProfessionScreenColors.professionOverviewHeroSubtitle
                        : ProfessionScreenColors
                              .professionOverviewHeroLightSubtitle,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          AppSizes.gapW8,
          Container(
            foregroundDecoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: ProfessionScreenColors.professionOverviewRingBorder,
                width: AppSizes.scale(2),
              ),
              boxShadow: [
                BoxShadow(
                  color: ProfessionScreenColors.professionOverviewRingHalo,
                  blurRadius: AppSizes.scale(0),
                  spreadRadius: AppSizes.scale(2),
                ),
              ],
            ),
            child: LevelRing(
              value: progress,
              size: AppSizes.scale(66),
              strokeWidth: AppSizes.scale(8),
              innerInset: AppSizes.scale(8),
              color: ProfessionScreenColors.professionOverviewRingColor,
              trackColor: ProfessionScreenColors.professionOverviewRingTrack,
              innerColor: ProfessionScreenColors.professionOverviewRingCenter,
              showGlow: false,
              child: Text(
                'Lv $level',
                maxLines: 1,
                style: textTheme.labelMedium?.copyWith(
                  color: ProfessionScreenColors.professionOverviewRingText,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
