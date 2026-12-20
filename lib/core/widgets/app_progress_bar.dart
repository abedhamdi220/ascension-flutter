import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';


class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    required this.value,
    super.key,
    this.color,
    this.height,
    this.gradient,
    this.trackColor,
    this.semanticLabel,
  });

  final double value;
  final Color? color;
  final double? height;
  final Gradient? gradient;
  final Color? trackColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0).toDouble();
    final radius = BorderRadius.circular(AppSizes.radiusBar);

    return Semantics(
      label: semanticLabel,
      value: '${(v * 100).round()}%',
      child: ClipRRect(
        borderRadius: radius,
        child: Container(
          height: height ?? AppSizes.progressBarHeight,
          color: trackColor ?? p.outline,
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: v,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                gradient: color == null ? (gradient ?? p.goldGradient) : null,
                borderRadius: radius,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
