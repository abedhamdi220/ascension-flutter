import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';

class SkillActivityPill extends StatelessWidget {
  const SkillActivityPill({
    super.key,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final background = selected
        ? palette.chipSelectedBackground
        : palette.chipBackground;
    final text = selected ? palette.chipSelectedText : palette.chipText;
    final border = selected ? palette.chipSelectedBorder : palette.chipBorder;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(99),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minimumInteractiveDimension,
            ),
            child: Center(
              child: Ink(
                decoration: BoxDecoration(
                  color: background,
                  border: Border.all(color: border, width: selected ? 1.2 : 1),
                  borderRadius: BorderRadius.circular(99),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.s10,
                  vertical: AppSizes.s6,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: text,
                    fontSize: AppSizes.font(10, min: 9, max: 10.5),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SkillSectionTitle extends StatelessWidget {
  const SkillSectionTitle({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: palette.textPrimary,
              fontSize: AppSizes.font(12, min: 11, max: 12.5),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
        ),
        if (action != null && onAction != null)
          _DashedActionChip(label: action!, onTap: onAction!),
      ],
    );
  }
}

class _DashedActionChip extends StatelessWidget {
  const _DashedActionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = context.palette.gold;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(99),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minimumInteractiveDimension,
            ),
            child: Center(
              child: CustomPaint(
                painter: _DashedPillBorderPainter(color: accent),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSizes.s10,
                    vertical: AppSizes.scale(5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppSvgIcon(
                        AppAssets.iconPlus,
                        size: AppSizes.scale(13),
                        color: accent,
                      ),
                      SizedBox(width: AppSizes.s4),
                      Text(
                        label,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: accent,
                          fontSize: AppSizes.font(9, min: 9, max: 10),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedPillBorderPainter extends CustomPainter {
  const _DashedPillBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(size.height / 2),
        ),
      );
    final paint = Paint()
      ..color = color.withValues(alpha: 0.82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.scale(1.5);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math
            .min(distance + AppSizes.scale(4), metric.length)
            .toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += AppSizes.scale(7);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedPillBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}

class SkillStartButton extends StatelessWidget {
  const SkillStartButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  final String label;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onPressed != null && !loading;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: SizedBox(
        height: AppSizes.minimumInteractiveDimension,
        width: double.infinity,
        child: FilledButton(
          onPressed: enabled ? onPressed : null,
          child: loading
              ? AppButtonLoadingIndicator(
                  color: palette.onPrimary,
                  size: AppSizes.scale(17),
                )
              : Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: AppSizes.font(12, min: 11.5, max: 12.5),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
        ),
      ),
    );
  }
}
