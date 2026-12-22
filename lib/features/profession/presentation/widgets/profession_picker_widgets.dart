import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/profession/presentation/theme/profession_palette.dart';

String professionIconAsset(String key) => switch (key) {
  'tour_guide' => AppAssets.iconProfessionCompass,
  'programmer' => AppAssets.iconProfessionCode,
  'designer' => AppAssets.iconProfessionPen,
  'entrepreneur' => AppAssets.iconProfessionBriefcase,
  'doctor' => AppAssets.iconProfessionMedical,
  'engineer' => AppAssets.iconProfessionRuler,
  _ => AppAssets.iconProfessionBriefcase,
};

String professionDescription(String key) => switch (key) {
  'tour_guide' => 'Storytelling & culture',
  'programmer' => 'Engineering & systems',
  'designer' => 'Visual & user experience',
  'entrepreneur' => 'Business & leadership',
  'doctor' => 'Clinical knowledge',
  'engineer' => 'Design & analysis',
  _ => 'Professional development',
};

class ProfessionPickerHero extends StatelessWidget {
  const ProfessionPickerHero({required this.visuals, super.key});

  final ProfessionPalette visuals;

  @override
  Widget build(BuildContext context) {

    return Container(
      constraints: const BoxConstraints(minHeight: 146),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: visuals.heroGradient,
        border: Border.all(color: visuals.heroBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          if (Theme.of(context).brightness == Brightness.dark)
            Positioned(
              left: 10,
              top: 0,
              bottom: 0,
              width: 116,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 0.75,
                      colors: [ProfessionPalettes.selectionGlow, Colors.transparent],
                      stops: [0.0, 0.65],
                    ),
                  ),
                ),
              ),
            ),
          Row(
            textDirection: TextDirection.ltr,
            children: [
              SizedBox(
                width: 72,
                child: Center(
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      gradient: visuals.emblemGradient,
                      border: Border.all(color: visuals.emblemBorder),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.31),
                          blurRadius: 16,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: AppSvgIcon(
                      AppAssets.iconProfessionCompass,
                      size: 31,
                      color: visuals.accent,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YOUR NEXT CHAPTER',
                      textAlign: TextAlign.left,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: visuals.eyebrow,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.7,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Build your professional identity',
                      textAlign: TextAlign.left,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: visuals.heroTitle,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Choose the path you want to master. Each profession has its own skill map.',
                      textAlign: TextAlign.left,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: visuals.heroSubtitle,
                        fontSize: 9,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );

  }
}

class ProfessionSelectedPath extends StatelessWidget {
  const ProfessionSelectedPath({
    required this.selectedName,
    required this.visuals,
    super.key,
  });

  final String selectedName;
  final ProfessionPalette visuals;

  @override
  Widget build(BuildContext context) {

    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.fromSTEB(11, 9, 11, 9),
      decoration: BoxDecoration(
        color: visuals.summaryBackground,
        border: Border.all(color: visuals.summaryBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(
            'Selected path',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: visuals.summaryText,
              fontSize: 10,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              selectedName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: visuals.selectedText,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

  }
}

class ProfessionCustomProfessionButton extends StatelessWidget {
  const ProfessionCustomProfessionButton({
    required this.visuals,
    required this.onTap,
    super.key,
  });

  final ProfessionPalette visuals;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {

    final strings = AppStrings.instance;
    final radius = BorderRadius.circular(12);
    return CustomPaint(
      foregroundPainter: _DashedRoundedBorderPainter(
        color: visuals.customBorder,
        radius: 12,
      ),
      child: Material(
        color: visuals.customBackground,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minimumInteractiveDimension,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppSvgIcon(
                      AppAssets.iconPlus,
                      size: 15,
                      color: visuals.accent,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      strings.stageThreeText('profession_custom'),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: visuals.customText,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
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

class ProfessionOptionCard extends StatelessWidget {
  const ProfessionOptionCard({
    required this.name,
    required this.description,
    required this.iconAsset,
    required this.selected,
    required this.visuals,
    required this.compact,
    required this.onTap,
    super.key,
  });

  final String name;
  final String description;
  final String iconAsset;
  final bool selected;
  final ProfessionPalette visuals;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(13);
    return Semantics(
      button: true,
      selected: selected,
      label: '$name. $description',
      child: Container(
          decoration: BoxDecoration(
            color: selected
                ? visuals.selectedCardBackground
                : visuals.cardBackground,
            border: Border.all(
              color: selected
                  ? visuals.selectedCardBorder
                  : visuals.cardBorder,
            ),
            borderRadius: radius,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Stack(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 7 : 10,
                      vertical: compact ? 8 : 9,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: visuals.glyphBackground,
                            border: Border.all(color: visuals.glyphBorder),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          alignment: Alignment.center,
                          child: AppSvgIcon(
                            iconAsset,
                            size: 18,
                            color: visuals.accent,
                          ),
                        ),
                        SizedBox(width: compact ? 6 : 8),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: visuals.cardTitle,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      height: 1.2,
                                    ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: visuals.cardSubtitle,
                                      fontSize: 8,
                                      height: 1.35,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    PositionedDirectional(
                      top: 7,
                      end: 7,
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: visuals.selectionAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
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
    const strokeWidth = 1.2;
    const dashLength = 5.0;
    const dashGap = 3.5;
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dashLength)
            .clamp(0.0, metric.length)
            .toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashLength + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
