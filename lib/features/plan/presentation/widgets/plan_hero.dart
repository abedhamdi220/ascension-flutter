import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/widgets/app_asset_cover.dart';

class PlanHero extends StatelessWidget {
  const PlanHero({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? AppColors.skillSessionRingTrack
        : AppColors.foundationBannerBorderLight;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSizes.scale(16)),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: AppAssetCover(
        assetPath: AppAssets.artworkSummit,
        height: AppSizes.scale(116),
        expandToFitChild: true,
        alignment: const Alignment(-0.32, 0),
        borderRadius: AppSizes.scale(16),
        imageOpacity: 0.86,
        imageColorFilter: const ColorFilter.matrix([
          0.884645,
          0.168258,
          0.016996,
          0,
          -0.035,
          0.050046,
          0.948311,
          0.016996,
          0,
          -0.035,
          0.050046,
          0.168258,
          0.851596,
          0,
          -0.035,
          0,
          0,
          0,
          1,
          0,
        ]),
        overlayGradient: const LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          stops: [0, 0.44, 1],
          colors: [
            AppColors.foundationBannerOverlayStart,
            AppColors.foundationBannerOverlayMiddle,
            AppColors.foundationBannerOverlayEnd,
          ],
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSizes.scale(15),
            AppSizes.scale(13),
            AppSizes.scale(15),
            AppSizes.scale(13),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'PLAN · COMMIT · ACHIEVE',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.foundationBannerEyebrow,
                  fontSize: 8,
                  letterSpacing: 1.75,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: AppSizes.scale(5)),
              Text(
                'Turn goals into achievements',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.foundationBannerTitle,
                  fontFamily: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.fontFamily,
                  fontSize: AppSizes.font(17, min: 16, max: 17),
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: AppSizes.scale(4)),
              Text(
                'One deliberate step at a time',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.foundationBannerSubtitle,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
