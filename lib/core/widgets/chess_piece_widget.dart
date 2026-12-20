import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';
import 'package:life_game/core/theme/app_colors.dart';

class ChessPieceWidget extends StatelessWidget {
  const ChessPieceWidget({
    required this.piece,
    required this.bandFill,
    required this.semanticLabel,
    this.size,
    this.skinKey,
    this.enableOnboardingEffects = false,
    this.showAmbientGlow = false,
    super.key,
  });

  final ChessPieceEnum piece;
  final double bandFill;
  final String semanticLabel;
  final double? size;
  final String? skinKey;

  /// Applies the drop-shadow and gold fill halo from the V11.4 `pc()` renderer.
  /// Kept false by default so other screens retain their original rendering.
  final bool enableOnboardingEffects;

  /// Applies the subtle radial aura from V11.4 `.pc::before` (`#C4A16A18`).
  final bool showAmbientGlow;

  String get _assetPath => AppAssets.chessPiece(
    piece,
    skinKey: skinKey ?? AppAssets.defaultChessPieceSkin,
  );

  @override
  Widget build(BuildContext context) {
    final dimension = size ?? AppSizes.characterPieceSize;
    final fill = bandFill.clamp(0.0, 1.0).toDouble();
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheSize = (dimension * pixelRatio).ceil().clamp(1, 2048).toInt();

    return Semantics(
      image: true,
      label: semanticLabel,
      child: SizedBox.square(
        dimension: dimension,
        child: RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            clipBehavior:
                (enableOnboardingEffects || showAmbientGlow)
                    ? Clip.none
                    : Clip.hardEdge,
            children: [
              if (showAmbientGlow)
                Positioned.fill(
                  child: Transform.scale(
                    scale: 1.44, // matches inset: -22% in CSS `.pc::before`
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.color18C4A16A, // #C4A16A18
                            AppColors.color00C4A16A,
                          ],
                          stops: [0.0, 0.68],
                        ),
                      ),
                    ),
                  ),
                ),
              if (enableOnboardingEffects)
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(0, AppSizes.scale(8)),
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(
                        sigmaX: 5,
                        sigmaY: 5,
                      ),
                      child: ColorFiltered(
                        colorFilter: const ColorFilter.mode(
                          AppColors.chessPieceShadow,
                          BlendMode.srcIn,
                        ),
                        child: Image.asset(
                          _assetPath,
                          cacheWidth: cacheSize,
                          cacheHeight: cacheSize,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ),
                  ),
                ),
              ColorFiltered(
                colorFilter: _basePieceTone,
                child: Image.asset(
                  _assetPath,
                  cacheWidth: cacheSize,
                  cacheHeight: cacheSize,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ),
              if (fill > 0) ...[
                if (enableOnboardingEffects)
                  ClipRect(
                    clipper: _BottomFillClipper(fill),
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(
                        sigmaX: 4,
                        sigmaY: 4,
                      ),
                      child: ColorFiltered(
                        colorFilter: const ColorFilter.mode(
                          AppColors.chessPieceGoldHighlight,
                          BlendMode.srcIn,
                        ),
                        child: Image.asset(
                          _assetPath,
                          cacheWidth: cacheSize,
                          cacheHeight: cacheSize,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ),
                  ),
                ClipRect(
                  clipper: _BottomFillClipper(fill),
                  child: Image.asset(
                    _assetPath,
                    cacheWidth: cacheSize,
                    cacheHeight: cacheSize,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

const ColorFilter _basePieceTone = ColorFilter.matrix([
  0.10268,
  0.34544,
  0.03488,
  0,
  -19.125,
  0.10268,
  0.34544,
  0.03488,
  0,
  -19.125,
  0.10268,
  0.34544,
  0.03488,
  0,
  -19.125,
  0,
  0,
  0,
  1,
  0,
]);

class _BottomFillClipper extends CustomClipper<Rect> {
  const _BottomFillClipper(this.fill);

  final double fill;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(
    0,
    size.height * (1 - fill),
    size.width,
    size.height * fill,
  );

  @override
  bool shouldReclip(_BottomFillClipper oldClipper) => oldClipper.fill != fill;
}
