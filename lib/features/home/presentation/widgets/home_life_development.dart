import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/features/home/presentation/widgets/home_header_widgets.dart';

class LifeDevelopment extends StatelessWidget {
  const LifeDevelopment({
    required this.foundationLevel,
    required this.foundationProgress,
    required this.professionLevel,
    required this.professionProgress,
    required this.businessLevel,
    required this.businessProgress,
    required this.businessUnavailable,
    required this.planLevel,
    required this.planProgress,
    super.key,
  });

  final int foundationLevel;
  final double foundationProgress;
  final int professionLevel;
  final double professionProgress;
  final int businessLevel;
  final double businessProgress;
  final bool businessUnavailable;
  final int planLevel;
  final double planProgress;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final p = context.palette;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final items = <_DevelopmentItemData>[
      _DevelopmentItemData(
        strings.homeFoundation,
        AppAssets.iconFoundation,
        p.zoneDeepFocus,
        foundationProgress,
        foundationLevel,
      ),
      _DevelopmentItemData(
        strings.homeProfession,
        AppAssets.iconStar,
        p.zoneSustained,
        professionProgress,
        professionLevel,
      ),
      _DevelopmentItemData(
        strings.homeBusiness,
        AppAssets.iconBusiness,
        p.zoneFragmented,
        businessProgress,
        businessLevel,
        unavailable: businessUnavailable,
      ),
      _DevelopmentItemData(
        strings.homePlan,
        AppAssets.iconTarget,
        AppColors.homePlanAccent,
        planProgress,
        planLevel,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: SectionLabel(text: strings.homeLifeDevelopment)),
            Text(
              strings.homeFourPillars,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: p.muted,
                fontSize: AppSizes.font(11, min: 10, max: 11),
              ),
            ),
          ],
        ),
        AppSizes.gapH8,
        LayoutBuilder(
          builder: (context, constraints) {
            final horizontalGap = AppSizes.scale(2);
            final itemWidth = (constraints.maxWidth / items.length)
                .clamp(0.0, double.infinity)
                .toDouble();
            final ringSize = math
                .min(
              AppSizes.scale(58),
              (itemWidth - horizontalGap * 2).clamp(0.0, double.infinity),
            )
                .toDouble();

            return Container(
              padding: EdgeInsets.fromLTRB(
                AppSizes.scale(6),
                AppSizes.scale(12),
                AppSizes.scale(6),
                AppSizes.scale(10),
              ),
              decoration: BoxDecoration(
                color: isLight
                    ? AppColors.homeStatsLightBackground
                    : AppColors.homeStatsDarkBackground,
                borderRadius: BorderRadius.circular(AppSizes.scale(15)),
                border: Border.all(
                  color: isLight
                      ? AppColors.homeStatsLightBorder
                      : AppColors.homeStatsDarkBorder,
                ),
              ),
              child: Row(
                // Keep the declared pillar order left-to-right for the
                // English application: Foundation, Profession, Business, Plan.
                textDirection: TextDirection.ltr,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: items
                    .map(
                      (item) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalGap,
                      ),
                      child: _DevelopmentItem(
                        data: item,
                        ringSize: ringSize,
                      ),
                    ),
                  ),
                )
                    .toList(growable: false),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _DevelopmentItemData {
  const _DevelopmentItemData(
      this.name,
      this.iconAssetPath,
      this.color,
      this.progress,
      this.level, {
        this.unavailable = false,
      });

  final String name;
  final String iconAssetPath;
  final Color color;
  final double progress;
  final int level;
  final bool unavailable;
}

class _DevelopmentItem extends StatelessWidget {
  const _DevelopmentItem({required this.data, required this.ringSize});

  final _DevelopmentItemData data;
  final double ringSize;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final strings = AppStrings.instance;
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LevelRing(
          value: data.progress,
          size: ringSize,
          strokeWidth: AppSizes.scale(5.5),
          color: isLight ? AppColors.homeStatsLightRing : data.color,
          trackColor: isLight
              ? AppColors.homeStatsLightRingTrack
              : AppColors.homeStatsDarkRingTrack,
          innerColor: isLight
              ? AppColors.homeStatsLightBackground
              : AppColors.homeStatsDarkRingCenter,
          innerInset: AppSizes.scale(11),
          showGlow: false,
          child: Padding(
            padding: EdgeInsets.all(AppSizes.scale(4)),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppSvgIcon(
                      data.iconAssetPath,
                      size: AppSizes.scale(16),
                      color: data.color,
                    ),
                    SizedBox(height: AppSizes.scale(2)),
                    Text(
                      data.unavailable
                          ? '—'
                          : '${(data.progress * 100).round()}%',
                      maxLines: 1,
                      softWrap: false,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: AppSizes.font(11, min: 10, max: 12),
                        height: 1.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: AppSizes.s6),
        Text(
          data.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontSize: AppSizes.font(9, min: 9, max: 10),
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          data.unavailable ? 'Unavailable' : strings.homeLevelShort(data.level),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: p.muted,
            fontSize: AppSizes.font(8, min: 8, max: 9),
          ),
        ),
      ],
    );
  }
}