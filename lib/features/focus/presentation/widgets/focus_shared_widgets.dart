import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_asset_cover.dart';

class FocusSheetHandle extends StatelessWidget {
  const FocusSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Container(
        width: AppSizes.s40,
        height: AppSizes.s4,
        decoration: BoxDecoration(
          color: p.muted.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        ),
      ),
    );
  }
}

class FocusSheetTitle extends StatelessWidget {
  const FocusSheetTitle({required this.title, this.subtitle, super.key});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      if (subtitle != null) ...[
        AppSizes.gapH4,
        Text(
          subtitle!,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: context.palette.muted, height: 1.4),
        ),
      ],
    ],
  );
}

class FocusHeroBanner extends StatelessWidget {
  const FocusHeroBanner({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.height = 104,
    this.editorial = false,
    super.key,
  });

  // CSS filter equivalent for the V11.4 editorial image: saturate(.78)
  // followed by contrast(1.07), applied to the image only (not the overlay).
  static const List<double> _editorialImageColorMatrix = [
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
  ];

  final String eyebrow;
  final String title;
  final String subtitle;
  final double height;
  final bool editorial;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final radius = BorderRadius.circular(AppSizes.radiusCard);
    final editorialOverlay = LinearGradient(
      // Life Game's shipped interface is LTR: keep the readable copy and
      // strongest contrast on the left side of the image.
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: isLight
          ? [
              AppColors.foundationBannerLightOverlayStart,
              AppColors.foundationBannerLightOverlayMiddle,
              AppColors.foundationBannerLightOverlayEnd,
            ]
          : [
              AppColors.foundationBannerOverlayStart,
              AppColors.foundationBannerOverlayMiddle,
              AppColors.foundationBannerOverlayEnd,
            ],
      stops: const [0, 0.44, 1],
    );

    final Widget bannerCopy;
    if (editorial) {
      bannerCopy = Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSizes.scale(15),
          vertical: AppSizes.scale(13),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final editorialWidth =
                (constraints.maxWidth + AppSizes.scale(30)) * 0.88;
            final copyWidth = editorialWidth
                .clamp(0.0, constraints.maxWidth)
                .toDouble();

            return Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: copyWidth,
                child: _buildEditorialCopy(context),
              ),
            );
          },
        ),
      );
    } else {
      // Preserve the existing non-editorial banner layout for any future
      // callers; the V11.4 refinements below are opt-in only.
      bannerCopy = Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSizes.s16,
          vertical: AppSizes.s10,
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 250),
            child: _buildLegacyCopy(context),
          ),
        ),
      );
    }

    final imageCover = AppAssetCover(
      assetPath: AppAssets.artworkBrain,
      height: height,
      expandToFitChild: editorial,
      alignment: editorial ? const Alignment(-0.32, 0) : Alignment.center,
      imageOpacity: editorial ? 0.86 : 1,
      imageColorFilter: editorial
          ? const ColorFilter.matrix(_editorialImageColorMatrix)
          : null,
      overlayGradient: editorial ? editorialOverlay : null,
      child: bannerCopy,
    );

    if (!editorial) {
      return ClipRRect(borderRadius: radius, child: imageCover);
    }

    final borderColor = isLight
        ? AppColors.foundationBannerBorderLight
        : AppColors.foundationBannerBorderDark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.focusButtonDarkShadow,
            offset: Offset(0, AppSizes.scale(8)),
            blurRadius: AppSizes.scale(20),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: borderColor),
      ),
      child: ClipRRect(borderRadius: radius, child: imageCover),
    );
  }

  Widget _buildEditorialCopy(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        eyebrow,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.start,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.foundationBannerEyebrow,
          fontSize: 8,
          letterSpacing: 1.75,
          fontWeight: FontWeight.w700,
        ),
      ),
      SizedBox(height: AppSizes.scale(5)),
      Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.start,
        style: AppTextTheme.brand(
          size: 17,
          color: AppColors.foundationBannerTitle,
        ).copyWith(height: 1.2),
      ),
      SizedBox(height: AppSizes.scale(4)),
      Text(
        subtitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.start,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppColors.foundationBannerSubtitle,
          fontSize: 9,
          height: 1.35,
        ),
      ),
    ],
  );

  Widget _buildLegacyCopy(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        eyebrow,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.start,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: context.palette.gold,
          letterSpacing: 1.1,
          fontWeight: FontWeight.w700,
        ),
      ),
      AppSizes.gapH4,
      Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.start,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: context.palette.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
      Text(
        subtitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.start,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: context.palette.onSurface.withValues(alpha: 0.78),
          height: 1.25,
        ),
      ),
    ],
  );
}
