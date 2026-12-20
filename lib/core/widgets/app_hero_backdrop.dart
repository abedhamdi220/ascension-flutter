import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_colors.dart';


class AppHeroBackdrop extends StatelessWidget {
  const AppHeroBackdrop({
    required this.assetPath,
    this.height,
    this.alignment = Alignment.center,
    this.imageOpacity = 1,
    super.key,
  });

  final String assetPath;
  final double? height;
  final AlignmentGeometry alignment;
  final double imageOpacity;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final targetHeight = height ?? AppSizes.homeCoverHeight;
    final sourceWidth = AppAssets.coverSourceWidths[assetPath];
    final sourceHeight = AppAssets.coverSourceHeights[assetPath];
    final sourceAspect = sourceWidth == null || sourceHeight == null
        ? null
        : sourceWidth / sourceHeight;
    final targetAspect = targetHeight <= 0 ? 1.0 : size.width / targetHeight;
    final decodeWidth = sourceAspect != null && sourceAspect > targetAspect
        ? (targetHeight * pixelRatio * sourceAspect).round()
        : (size.width * pixelRatio).round();
    final cacheWidth = sourceWidth == null
        ? decodeWidth.clamp(1, 4096).toInt()
        : decodeWidth.clamp(1, sourceWidth).toInt();

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: targetHeight,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.black, AppColors.black, Colors.transparent],
              stops: [0, 0.45, 1],
            ).createShader(bounds),
            child: Image.asset(
              assetPath,
              width: size.width,
              height: targetHeight,
              cacheWidth: cacheWidth,
              opacity: AlwaysStoppedAnimation(
                imageOpacity.clamp(0.0, 1.0).toDouble(),
              ),
              fit: BoxFit.cover,
              alignment: alignment,
              filterQuality: FilterQuality.medium,
              errorBuilder: (context, error, stackTrace) =>
                  ColoredBox(color: context.palette.background),
            ),
          ),
        ),
      ),
    );
  }
}
