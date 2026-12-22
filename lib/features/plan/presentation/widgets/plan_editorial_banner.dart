import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_asset_cover.dart';

/// Editorial Summit banner used by the Plan and Goal completion surfaces.
///
/// Keeps the V11.4 artwork treatment local to the Plan feature rather than
/// changing the shared AppAssetCover behavior used by other features.
class PlanEditorialBanner extends StatelessWidget {
  const PlanEditorialBanner({
    required this.eyebrow,
    required this.title,
    required this.supportingLine,
    super.key,
    this.titleMaxLines = 1,
    this.supportingMaxLines = 1,
  });

  final String eyebrow;
  final String title;
  final String supportingLine;
  final int titleMaxLines;
  final int supportingMaxLines;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final editorialGradient = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        Colors.black.withValues(alpha: 0.76),
        Colors.black.withValues(alpha: 0.46),
        Colors.black.withValues(alpha: 0.08),
      ],
      stops: const [0, 0.58, 1],
    );

    return AppAssetCover(
      assetPath: AppAssets.artworkSummit,
      height: AppSizes.scale(116),
      expandToFitChild: true,
      alignment: const Alignment(-0.32, 0),
      borderRadius: AppSizes.scale(16),
      imageOpacity: 0.86,
      imageColorFilter: const ColorFilter.matrix(<double>[
        0.8847,
        -0.3694,
        0.1672,
        0,
        -8.96,
        0.0509,
        1.0020,
        0.0170,
        0,
        -8.96,
        0.0509,
        0.1684,
        0.8516,
        0,
        -8.96,
        0,
        0,
        0,
        1,
        0,
      ]),
      overlayGradient: editorialGradient,
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSizes.scale(15),
          AppSizes.scale(13),
          AppSizes.scale(15),
          AppSizes.scale(13),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              eyebrow,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: palette.gold,
                fontSize: AppSizes.scale(8),
                fontWeight: FontWeight.w700,
                letterSpacing: AppSizes.scale(1.1),
              ),
            ),
            AppSizes.gapH4,
            Text(
              title,
              maxLines: titleMaxLines,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontSize: AppSizes.scale(17),
                height: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              supportingLine,
              maxLines: supportingMaxLines,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.84),
                fontSize: AppSizes.scale(9),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
