import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';

class AppAssetCover extends StatelessWidget {
  const AppAssetCover({
    required this.assetPath,
    required this.height,
    this.alignment = Alignment.center,
    this.borderRadius,
    this.imageOpacity = 1,
    this.imageColorFilter,
    this.overlayGradient,
    this.child,
    super.key,
  });

  final String assetPath;
  final double height;
  final AlignmentGeometry alignment;
  final double? borderRadius;
  final double imageOpacity;
  final ColorFilter? imageColorFilter;
  final Gradient? overlayGradient;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final background = context.palette.background;
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius ?? AppSizes.radiusCard),
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final logicalWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
            final sourceWidth = AppAssets.coverSourceWidths[assetPath];
            final sourceHeight = AppAssets.coverSourceHeights[assetPath];
            final sourceAspect = sourceWidth == null || sourceHeight == null
                ? null
                : sourceWidth / sourceHeight;
            final containerAspect = height <= 0 ? 1.0 : logicalWidth / height;
            final requestedWidth =
                sourceAspect != null && sourceAspect > containerAspect
                ? (height * pixelRatio * sourceAspect).round()
                : (logicalWidth * pixelRatio).round();
            final cacheWidth = sourceWidth == null
                ? requestedWidth.clamp(1, 4096).toInt()
                : requestedWidth.clamp(1, sourceWidth).toInt();

            final image = Image.asset(
              assetPath,
              cacheWidth: cacheWidth,
              fit: BoxFit.cover,
              alignment: alignment,
              filterQuality: FilterQuality.medium,
              errorBuilder: (context, error, stackTrace) =>
                  ColoredBox(color: context.palette.surface),
            );
            final imageFilter = imageColorFilter;
            final displayedImage = imageFilter == null
                ? image
                : ColorFiltered(
                    colorFilter: imageFilter,
                    child: image,
                  );
            final opacity = imageOpacity.clamp(0, 1).toDouble();

            return Stack(
              fit: StackFit.expand,
              children: [
                if (opacity == 1)
                  displayedImage
                else
                  Opacity(opacity: opacity, child: displayedImage),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: overlayGradient ??
                        LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            background.withValues(alpha: 0.02),
                            background.withValues(alpha: 0.32),
                            background.withValues(alpha: 0.96),
                          ],
                          stops: const [0, 0.52, 1],
                        ),
                  ),
                ),
                ?child,
              ],
            );
          },
        ),
      ),
    );
  }
}
