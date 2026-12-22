import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/features/foundation/presentation/theme/foundation_palette.dart';

class FoundationIntro extends StatelessWidget {
  const FoundationIntro({super.key, required this.coreSkillCount});

  final int coreSkillCount;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'BODY · STRENGTH · BALANCE',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.end,
                style: textTheme.labelSmall?.copyWith(
                  color: isDark
                      ? FoundationPalette.foundationIntroAccentDark
                      : FoundationPalette.foundationIntroAccentLight,
                  fontSize: AppSizes.font(8, min: 8, max: 8),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.7,
                ),
              ),
              SizedBox(height: AppSizes.scale(2)),
              Text(
                'Build your foundation',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.end,
                style: textTheme.titleLarge?.copyWith(
                  color: isDark
                      ? FoundationPalette.foundationIntroTitleDark
                      : FoundationPalette.foundationIntroTitleLight,
                  fontFamily: 'PlayfairDisplay',
                  fontSize: AppSizes.font(15, min: 14, max: 16),
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        AppSizes.gapW10,
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: AppSizes.scale(110)),
          child: Text(
            '$coreSkillCount core skills',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            textDirection: TextDirection.ltr,
            style: textTheme.labelSmall?.copyWith(
              color: isDark
                  ? AppColors.foundationIntroMetaDark
                  : AppColors.foundationIntroMetaLight,
              fontSize: AppSizes.font(10, min: 10, max: 10),
              fontWeight: FontWeight.w500,
            ),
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
    final radius = BorderRadius.circular(AppSizes.scale(16));

    return Container(
      width: double.infinity,
      height: AppSizes.scale(116),
      decoration: BoxDecoration(
        borderRadius: radius,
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
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned.fill(
              child: Opacity(
                opacity: 0.86,
                child: ColorFiltered(
                  colorFilter: const ColorFilter.matrix([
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
                  child: Image.asset(
                    AppAssets.artworkFoundationStrength,
                    fit: BoxFit.cover,
                    alignment: const Alignment(-0.32, 0),
                    errorBuilder: (context, error, stackTrace) => ColoredBox(
                      color: FoundationPalette.foundationSummaryDarkStart,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    // V11.4 dark art copy is on the right; its overlay fades left.
                    begin: isDark
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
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
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.scale(15),
                  vertical: AppSizes.scale(13),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // V11.4's reviewed photo-copy allows 88% of the content
                    // width for both title and supporting text.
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
                                    fontSize: AppSizes.font(
                                      17,
                                      min: 15,
                                      max: 18,
                                    ),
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
          ],
        ),
      ),
    );
  }
}
