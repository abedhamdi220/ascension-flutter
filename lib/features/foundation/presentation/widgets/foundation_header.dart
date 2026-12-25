import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_asset_cover.dart';

class FoundationIntro extends StatelessWidget {
  const FoundationIntro({super.key, required this.coreSkillCount});

  final int coreSkillCount;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    final compact = MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) >= 1.6;

    final eyebrowText = Text(
      'BODY · STRENGTH · BALANCE',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.start,
      style: textTheme.labelSmall?.copyWith(
        color: palette.gold,
        fontSize: AppSizes.font(9, min: 9, max: 10),
        fontWeight: FontWeight.w700,
        letterSpacing: 1.15,
      ),
    );
    final titleText = Text(
      'Build your foundation',
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.start,
      style: textTheme.titleMedium?.copyWith(
        color: palette.onSurface,
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
    );
    final metaText = Text(
      '$coreSkillCount core skills',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.end,
      textDirection: TextDirection.ltr,
      style: textTheme.bodySmall?.copyWith(
        color: palette.muted,
        fontSize: AppSizes.font(9, min: 9, max: 10),
      ),
    );

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              eyebrowText,
              SizedBox(height: AppSizes.s4),
              titleText,
            ],
          ),
          SizedBox(height: AppSizes.s4),
          metaText,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              eyebrowText,
              SizedBox(height: AppSizes.s4),
              titleText,
            ],
          ),
        ),
        AppSizes.gapW10,
        Padding(
          padding: EdgeInsets.only(bottom: AppSizes.s4),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: AppSizes.scale(110)),
            child: metaText,
          ),
        ),
      ],
    );
  }
}

class FoundationHeroBanner extends StatelessWidget {
  const FoundationHeroBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final radius = AppSizes.scale(16);

    final overlayGradient = LinearGradient(
      // V11.4's reviewed photo-copy is on the right in dark mode.
      begin: isDark ? Alignment.centerRight : Alignment.centerLeft,
      end: isDark ? Alignment.centerLeft : Alignment.centerRight,
      colors: isDark
          ? [
        AppColors.foundationBannerOverlayStart,
        AppColors.foundationBannerOverlayMiddle,
        AppColors.foundationBannerOverlayEnd,
      ]
          : [
        AppColors.foundationBannerLightOverlayStart,
        AppColors.foundationBannerLightOverlayMiddle,
        AppColors.foundationBannerLightOverlayEnd,
      ],
      stops: isDark ? const [0, 0.44, 1] : const [0, 0.42, 1],
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: isDark
              ? AppColors.foundationBannerBorderDark
              : AppColors.foundationBannerBorderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.267),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: AppAssetCover(
        assetPath: AppAssets.artworkFoundationStrength,
        height: AppSizes.scale(116),
        expandToFitChild: true,
        alignment: const Alignment(-0.32, 0),
        borderRadius: radius,
        imageOpacity: 0.86,
        imageColorFilter: const ColorFilter.matrix([
          0.884645,
          0.168353,
          0.016996,
          0,
          -8.96,
          0.050047,
          1.002058,
          0.016996,
          0,
          -8.96,
          0.050047,
          0.168353,
          0.851596,
          0,
          -8.96,
          0,
          0,
          0,
          1,
          0,
        ]),
        overlayGradient: overlayGradient,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSizes.scale(15),
            vertical: AppSizes.scale(13),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Keep the reviewed 88% copy width while allowing the banner
              // height to grow naturally when text scaling increases.
              final copyWidth = constraints.maxWidth * 0.88;
              return Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: copyWidth,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        SizedBox(
                          width: copyWidth,
                          child: Text(
                            'FOUNDATION TRAINING',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.end,
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.foundationBannerEyebrow,
                              fontSize: AppSizes.font(8, min: 8, max: 8),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.75,
                            ),
                          ),
                        ),
                        SizedBox(height: AppSizes.scale(5)),
                        SizedBox(
                          width: copyWidth,
                          child: Text(
                            'Train strength & balance',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.end,
                            style: textTheme.titleMedium?.copyWith(
                              color: AppColors.foundationBannerTitle,
                              fontFamily: 'PlayfairDisplay',
                              fontSize: AppSizes.font(17, min: 15, max: 18),
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        SizedBox(height: AppSizes.scale(4)),
                        SizedBox(
                          width: copyWidth,
                          child: Text(
                            'Build a stronger body, one session at a time',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.end,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.foundationBannerSubtitle,
                              fontSize: AppSizes.font(9, min: 8, max: 10),
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}