import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/foundation/presentation/theme/foundation_palette.dart';

class AddFoundationSkillCard extends StatelessWidget {
  const AddFoundationSkillCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? AppColors.foundationAddDarkBackground
        : FoundationPalette.foundationAddLightBackground;
    final borderColor = isDark
        ? FoundationPalette.foundationAddDarkBorder
        : FoundationPalette.foundationAddLightBorder;
    final foreground = isDark
        ? FoundationPalette.foundationAddDarkText
        : FoundationPalette.foundationAddLightText;
    final radius = BorderRadius.circular(AppSizes.scale(12));

    return CustomPaint(
      foregroundPainter: _DashedRoundedBorderPainter(
        color: borderColor,
        radius: AppSizes.scale(12),
      ),
      child: Material(
        color: background,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minimumInteractiveDimension,
            ),
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.scale(9),
                  vertical: AppSizes.scale(9),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppSvgIcon(
                      AppAssets.iconPlus,
                      size: AppSizes.scale(15),
                      color: foreground,
                    ),
                    SizedBox(width: AppSizes.scale(7)),
                    Flexible(
                      child: Text(
                        AppStrings.instance.stageThreeText('profession_add_skill'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: foreground,
                          fontSize: AppSizes.font(11, min: 10, max: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

}

class _DashedRoundedBorderPainter extends CustomPainter {
  const _DashedRoundedBorderPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final borderRect = rect.deflate(0.75);
    final borderPath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(borderRect, Radius.circular(radius)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final dashedPath = Path();

    for (final metric in borderPath.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 4).clamp(0.0, metric.length).toDouble();
        dashedPath.addPath(metric.extractPath(distance, end), Offset.zero);
        distance += 7;
      }
    }
    canvas.drawPath(dashedPath, paint);
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
