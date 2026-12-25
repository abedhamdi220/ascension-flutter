import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/theme/app_colors.dart';

class ProfileCoverBackdrop extends StatelessWidget {
  const ProfileCoverBackdrop({super.key});

  // Approximates CSS `filter: saturate(.72) contrast(1.07)`.
  static const ColorFilter _coverFilter = ColorFilter.matrix([
    0.835,
    0.200,
    0.020,
    0,
    -9.0,
    0.059,
    0.996,
    0.020,
    0,
    -9.0,
    0.059,
    0.200,
    0.796,
    0,
    -9.0,
    0,
    0,
    0,
    1,
    0,
  ]);

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.45, 1.0],
          colors: [Colors.black, Colors.black, Colors.transparent],
        ).createShader(bounds),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColorFiltered(
              colorFilter: _coverFilter,
              child: Image.asset(
                AppAssets.coverSplash,
                fit: BoxFit.cover,
                alignment: const Alignment(0.38, 0), // 69% center
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.profileCoverTopScrim, // Protects light status icons and cover title.
                    AppColors.color70090A0B, // #090A0B70
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
