import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/attention_rules.dart';
import 'package:life_game/core/theme/app_theme.dart';


class AttentionBar extends StatelessWidget {
  const AttentionBar({
    required this.value,
    super.key,
    this.barHeight,
    this.segmentGap = 0,
    this.segmentRadius,
    this.markerHeight,
    this.markerWidth,
    this.markerTop,
    this.markerRadius,
  });

  final double value;
  final double? barHeight;
  final double segmentGap;
  final double? segmentRadius;
  final double? markerHeight;
  final double? markerWidth;
  final double? markerTop;
  final double? markerRadius;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final attention = AttentionRules.clamp(value);

    final markerFromLeft = 1 - (attention / EconomyConfig.maxAttention);
    final resolvedBarHeight = barHeight ?? AppSizes.zoneBarHeight;
    final resolvedSegmentRadius = segmentRadius ?? AppSizes.radiusBar;
    final zoneColors = [
      palette.zoneCritical,
      palette.zonePopcorn,
      palette.zoneFragmented,
      palette.zoneSustained,
      palette.zoneDeepFocus,
    ];

    return SizedBox(
      height: resolvedBarHeight + AppSizes.s12,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final marker = (constraints.maxWidth * markerFromLeft)
              .clamp(0.0, constraints.maxWidth)
              .toDouble();
          final resolvedMarkerHeight = markerHeight ?? constraints.maxHeight;
          final resolvedMarkerWidth = markerWidth ?? AppSizes.s4;
          final resolvedMarkerTop = markerTop ??
              (constraints.maxHeight - resolvedMarkerHeight) / 2;
          final segments = Row(
            textDirection: TextDirection.rtl,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < zoneColors.length; index++) ...[
                Expanded(
                  child: segmentGap > 0
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(
                            resolvedSegmentRadius,
                          ),
                          child: ColoredBox(color: zoneColors[index]),
                        )
                      : ColoredBox(color: zoneColors[index]),
                ),
                if (segmentGap > 0 && index < zoneColors.length - 1)
                  SizedBox(width: segmentGap),
              ],
            ],
          );

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                top: AppSizes.s6,
                bottom: AppSizes.s6,
                child: segmentGap > 0
                    ? segments
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(
                          resolvedSegmentRadius,
                        ),
                        child: segments,
                      ),
              ),
              Positioned(
                left: marker - (resolvedMarkerWidth / 2),
                top: resolvedMarkerTop,
                height: resolvedMarkerHeight,
                child: Container(
                  width: resolvedMarkerWidth,
                  decoration: BoxDecoration(
                    color: palette.onSurface,
                    borderRadius: BorderRadius.circular(
                      markerRadius ?? AppSizes.radiusBar,
                    ),
                    border: Border.all(
                      color: palette.background,
                      width: AppSizes.borderWidth,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: palette.background.withValues(alpha: 0.65),
                        blurRadius: AppSizes.s4,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
