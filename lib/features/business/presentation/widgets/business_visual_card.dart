import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/widgets/app_asset_cover.dart';

/// Editorial dashboard card from the V11.4 reference.
/// The illustration is deliberately non-data-bearing: real financial values
/// remain in the BusinessController summary cards below this visual.
class BusinessVisualCard extends StatelessWidget {
  const BusinessVisualCard({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.useArtworkBackground = true,
    super.key,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  /// Project detail keeps the previous artwork treatment until its dedicated
  /// screen pass. The dashboard uses the pure editorial reference treatment.
  final bool useArtworkBackground;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final start = isLight
        ? AppColors.businessVisualLightStart
        : AppColors.businessVisualDarkStart;
    final end = isLight
        ? AppColors.businessVisualLightEnd
        : AppColors.businessVisualDarkEnd;
    final border = isLight
        ? AppColors.businessVisualLightBorder
        : AppColors.businessVisualDarkBorder;

    final content = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 11, 12, 8),
      child: Directionality(
        // Preserve the English editorial chart's explicit LTR coordinate order.
        textDirection: TextDirection.ltr,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: useArtworkBackground
              ? MainAxisSize.max
              : MainAxisSize.min,
          children: [
            Text(
              eyebrow.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.businessVisualEyebrow,
                fontSize: 8,
                height: 1.2,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.7,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.businessVisualTitle,
                fontFamily: AppFontFamilies.brand,
                fontSize: 17,
                height: 1.25,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.businessVisualSubtitle,
                fontSize: 9,
                height: 1.35,
              ),
            ),
            if (useArtworkBackground) const Spacer(),
            const SizedBox(height: 2),
            const SizedBox(
              width: double.infinity,
              height: 70,
              child: CustomPaint(painter: _BusinessTrendPainter()),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'FINANCIAL OVERVIEW',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.businessVisualFooter,
                    fontSize: 7,
                    height: 1.2,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.circle,
                      size: 6,
                      color: AppColors.businessVisualChartPoint,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Growth trend',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.businessVisualChartLine,
                        fontSize: 8,
                        height: 1.2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (useArtworkBackground) {
      // Preserve the existing Project Detail treatment for its upcoming
      // screen-specific review; the dashboard explicitly opts out of this.
      return AppAssetCover(
        assetPath: AppAssets.artworkBusiness,
        height: 166,
        alignment: const Alignment(0, -0.35),
        borderRadius: 15,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.black.withValues(alpha: 0.30),
                AppColors.black.withValues(alpha: 0.88),
              ],
            ),
          ),
          child: content,
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [start, end],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
      ),
      child: content,
    );
  }
}

class _BusinessTrendPainter extends CustomPainter {
  const _BusinessTrendPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    canvas.save();
    // SVG viewBox="0 0 300 82" uses the default xMidYMid meet behavior.
    // Keep one scale factor and center the original coordinate system instead
    // of stretching the chart independently on each axis.
    final scale = (size.width / 300).clamp(0.0, size.height / 82).toDouble();
    final scaledWidth = 300 * scale;
    final scaledHeight = 82 * scale;
    canvas.translate(
      (size.width - scaledWidth) / 2,
      (size.height - scaledHeight) / 2,
    );
    canvas.scale(scale, scale);

    final gridPaint = Paint()
      ..color = AppColors.businessVisualGrid
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (final y in [24.0, 46.0, 68.0]) {
      var x = 4.0;
      while (x < 296) {
        final dashEnd = (x + 3).clamp(0.0, 296.0).toDouble();
        canvas.drawLine(Offset(x, y), Offset(dashEnd, y), gridPaint);
        x += 8;
      }
    }

    final areaLine = Path()
      ..moveTo(8, 66)
      ..lineTo(48, 57)
      ..lineTo(88, 61)
      ..lineTo(128, 42)
      ..lineTo(168, 47)
      ..lineTo(208, 26)
      ..lineTo(248, 31)
      ..lineTo(292, 8);
    final area = Path.from(areaLine)
      ..lineTo(292, 78)
      ..lineTo(8, 78)
      ..close();
    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.businessVisualChartLine.withValues(alpha: 0.34),
          AppColors.businessVisualChartLine.withValues(alpha: 0),
        ],
      ).createShader(const Rect.fromLTWH(0, 0, 300, 82));
    canvas.drawPath(area, fill);

    final line = Paint()
      ..color = AppColors.businessVisualChartLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(areaLine, line);
    canvas.drawCircle(
      const Offset(292, 8),
      4,
      Paint()..color = AppColors.businessVisualChartPoint,
    );
    canvas.drawCircle(
      const Offset(292, 8),
      4,
      Paint()
        ..color = AppColors.businessVisualChartPointBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Render bars last, matching the SVG paint order in the HTML reference.
    // These are illustrative only; financial figures remain controller data.
    final bars = Paint()..color = AppColors.businessVisualChartBars;
    const barRects = [
      Rect.fromLTRB(31, 68, 39, 76),
      Rect.fromLTRB(71, 64, 79, 76),
      Rect.fromLTRB(111, 57, 119, 76),
      Rect.fromLTRB(151, 51, 159, 76),
      Rect.fromLTRB(191, 43, 199, 76),
      Rect.fromLTRB(231, 35, 239, 76),
    ];
    for (final rect in barRects) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)),
        bars,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BusinessTrendPainter oldDelegate) => false;
}
