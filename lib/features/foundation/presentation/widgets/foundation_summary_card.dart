import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/widgets/app_progress_bar.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/foundation/presentation/theme/foundation_palette.dart';

class FoundationSummaryCard extends StatelessWidget {
  const FoundationSummaryCard({
    super.key,
    required this.level,
    required this.progress,
  });

  final int level;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final safeProgress = progress.isFinite
        ? progress.clamp(0.0, 1.0).toDouble()
        : 0.0;
    final percentage = (safeProgress * 100).round();
    final radius = BorderRadius.circular(AppSizes.scale(16));
    final backgroundColors = isDark
        ? [
            FoundationPalette.foundationSummaryDarkStart,
            FoundationPalette.foundationSummaryDarkMiddle,
            FoundationPalette.foundationSummaryDarkEnd,
          ]
        : [
            FoundationPalette.foundationSummaryLightStart,
            FoundationPalette.foundationSummaryLightMiddle,
            FoundationPalette.foundationSummaryLightEnd,
          ];
    final borderColor = isDark
        ? FoundationPalette.foundationSummaryDarkBorder
        : FoundationPalette.foundationSummaryLightBorder;
    final eyebrowColor = isDark
        ? FoundationPalette.foundationSummaryDarkEyebrow
        : FoundationPalette.foundationSummaryLightEyebrow;
    final levelColor = isDark
        ? FoundationPalette.foundationSummaryDarkLevel
        : FoundationPalette.foundationSummaryLightLevel;
    final progressTextColor = isDark
        ? FoundationPalette.foundationSummaryDarkProgressText
        : FoundationPalette.foundationSummaryLightProgressText;
    final textTheme = Theme.of(context).textTheme;
    final compactLayout = MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) >= 1.6;

    return Container(
      constraints: BoxConstraints(minHeight: AppSizes.scale(96)),
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.scale(12),
        vertical: AppSizes.scale(10),
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: isDark
              ? const Alignment(-0.93, -0.37)
              : const Alignment(-0.97, -0.26),
          end: isDark
              ? const Alignment(0.93, 0.37)
              : const Alignment(0.97, 0.26),
          colors: backgroundColors,
          stops: isDark ? const [0, 0.66, 1] : const [0, 0.62, 1],
        ),
        borderRadius: radius,
        border: Border.all(color: borderColor),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.52,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Colors.transparent,
                        FoundationPalette.foundationSummaryOverlay,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _FoundationSummaryMark(
                assetPath: AppAssets.foundationDumbbell,
                size: AppSizes.scale(50),
                iconSize: AppSizes.scale(22),
              ),
              SizedBox(width: AppSizes.scale(10)),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'OVERALL FOUNDATION',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.ltr,
                      style: textTheme.labelSmall?.copyWith(
                        color: eyebrowColor,
                        fontSize: AppSizes.font(8, min: 8, max: 8),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.7,
                      ),
                    ),
                    SizedBox(height: AppSizes.scale(4)),
                    Wrap(
                      spacing: AppSizes.scale(7),
                      runSpacing: AppSizes.scale(2),
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Level $level',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleLarge?.copyWith(
                            color: levelColor,
                            fontFamily: 'PlayfairDisplay',
                            fontSize: AppSizes.font(24, min: 21, max: 24),
                            height: 1.05,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '$percentage% progress',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: progressTextColor,
                            fontSize: AppSizes.font(11, min: 11, max: 11),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: AppSizes.scale(6)),
                    AppProgressBar(
                      value: safeProgress,
                      height: AppSizes.scale(5),
                      trackColor:
                          FoundationPalette.foundationSummaryProgressTrack,
                      gradient: const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          FoundationPalette.foundationSummaryProgressStart,
                          FoundationPalette.foundationSummaryProgressEnd,
                        ],
                      ),
                      semanticLabel: 'Overall Foundation',
                    ),
                  ],
                ),
              ),
              if (!compactLayout) ...[
                SizedBox(width: AppSizes.scale(10)),
                _FoundationSummaryMark(
                  assetPath: AppAssets.foundationCardio,
                  size: AppSizes.scale(50),
                  iconSize: AppSizes.scale(21),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _FoundationSummaryMark extends StatelessWidget {
  const _FoundationSummaryMark({
    required this.assetPath,
    required this.size,
    required this.iconSize,
  });

  final String assetPath;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(AppSizes.scale(13));

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isDark
            ? FoundationPalette.foundationSummaryDarkMarkBackground
            : FoundationPalette.foundationSummaryLightMarkBackground,
        borderRadius: radius,
        border: Border.all(
          color: isDark
              ? FoundationPalette.foundationSummaryDarkMarkBorder
              : FoundationPalette.foundationSummaryLightMarkBorder,
        ),
      ),
      alignment: Alignment.center,
      child: AppSvgIcon(
        assetPath,
        size: iconSize,
        color: isDark
            ? FoundationPalette.foundationSummaryDarkMarkColor
            : FoundationPalette.foundationSummaryLightMarkColor,
      ),
    );
  }
}
