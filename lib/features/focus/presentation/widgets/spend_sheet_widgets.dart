import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';

/// Small section heading used by the Spend activity and duration selectors.
class SpendSectionLabel extends StatelessWidget {
  const SpendSectionLabel({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      color: context.palette.muted,
      fontSize: AppSizes.font(12, min: 11, max: 13),
      fontWeight: FontWeight.w600,
    ),
  );
}

/// Renders the available Spend activities and delegates all mutations upward.
///
/// Selection, deletion confirmation, and persistence remain owned by the
/// SpendSheet state; this widget is presentation-only.
class SpendActivitySelector extends StatelessWidget {
  const SpendActivitySelector({
    required this.activities,
    required this.selectedId,
    required this.deletingId,
    required this.onActivitySelected,
    required this.onActivityDelete,
    required this.onAddActivity,
    super.key,
  });

  final List<SpendItemModel> activities;
  final String? selectedId;
  final String? deletingId;
  final ValueChanged<SpendItemModel> onActivitySelected;
  final ValueChanged<SpendItemModel> onActivityDelete;
  final VoidCallback onAddActivity;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (activities.isEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: AppSizes.s8),
            child: Text(
              'No active activities yet. Add one to start a Spend session.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: palette.muted, height: 1.35),
            ),
          ),
        Wrap(
          spacing: AppSizes.s8,
          runSpacing: AppSizes.s8,
          children: [
            ...activities.map(
              (item) => _SpendOptionChip(
                label: '${item.name} · loss ${item.lossPer10Min}% per 10 min',
                selected: selectedId == item.id,
                deleting: deletingId == item.id,
                onTap: () => onActivitySelected(item),
                onDelete: () => onActivityDelete(item),
              ),
            ),
            _SpendOptionChip(
              label: 'Add activity',
              selected: false,
              dashed: true,
              leading: const Icon(Icons.add, size: 13),
              onTap: onAddActivity,
            ),
          ],
        ),
      ],
    );
  }
}

/// Preset and custom duration controls. The owning screen keeps the controller
/// and the selected-duration state so this widget cannot start or mutate a
/// Spend session by itself.
class SpendDurationSelector extends StatelessWidget {
  const SpendDurationSelector({
    required this.customDuration,
    required this.selectedMinutes,
    required this.customMinutesController,
    required this.onPresetSelected,
    required this.onCustomSelected,
    required this.onCustomMinutesChanged,
    super.key,
  });

  static const _presets = [10, 20, 30, 60];

  final bool customDuration;
  final int selectedMinutes;
  final TextEditingController customMinutesController;
  final ValueChanged<int> onPresetSelected;
  final VoidCallback onCustomSelected;
  final VoidCallback onCustomMinutesChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inputFill = isDark
        ? AppColors.skillTreeNodeDarkLockedBackground
        : AppColors.colorFFF7F3EC;
    final inputBorderColor = isDark
        ? AppColors.onboardingDarkInputOutline
        : AppColors.skillTreeNodeLightBorder;
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.scale(11)),
      borderSide: BorderSide(color: inputBorderColor),
    );
    final inputFocusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.scale(11)),
      borderSide: BorderSide(color: context.palette.chipSelectedBorder),
    );

    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final compactOptions = textScale >= 1.5;

    Widget presetOption(int minutes, {required bool expanded}) =>
        _SpendOptionChip(
          label: '$minutes min',
          selected: !customDuration && selectedMinutes == minutes,
          expanded: expanded,
          onTap: () => onPresetSelected(minutes),
        );

    final customOption = _SpendOptionChip(
      label: 'Custom',
      selected: customDuration,
      dashed: !customDuration,
      expanded: !compactOptions,
      onTap: onCustomSelected,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final wrapOptions = compactOptions || constraints.maxWidth < 360;
            if (wrapOptions) {
              return Wrap(
                spacing: AppSizes.s6,
                runSpacing: AppSizes.s6,
                children: [
                  for (final minutes in _presets)
                    presetOption(minutes, expanded: false),
                  customOption,
                ],
              );
            }

            return Row(
              children: [
                for (final minutes in _presets) ...[
                  if (minutes != _presets.first) SizedBox(width: AppSizes.s6),
                  Expanded(child: presetOption(minutes, expanded: true)),
                ],
                SizedBox(width: AppSizes.s6),
                Expanded(child: customOption),
              ],
            );
          },
        ),
        if (customDuration) ...[
          AppSizes.gapH12,
          TextField(
            controller: customMinutesController,
            keyboardType: TextInputType.number,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: isDark
                  ? AppColors.surfacePanelDarkForeground
                  : AppColors.surfacePanelLightForeground,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              labelText: 'Minutes',
              suffixText: 'min',
              filled: true,
              fillColor: inputFill,
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppSizes.s14,
                vertical: AppSizes.s12,
              ),
              enabledBorder: inputBorder,
              focusedBorder: inputFocusedBorder,
              border: inputBorder,
            ),
            onChanged: (_) => onCustomMinutesChanged(),
          ),
        ],
      ],
    );
  }
}

/// The content inside the existing FocusPanel that previews attention loss.
/// The attention and loss calculations stay in the owning SpendSheet state.
class SpendAttentionSummary extends StatelessWidget {
  const SpendAttentionSummary({
    required this.currentAttention,
    required this.estimatedAfter,
    required this.durationMinutes,
    required this.lossPer10Min,
    required this.loss,
    required this.lossLabel,
    super.key,
  });

  final int currentAttention;
  final int estimatedAfter;
  final int durationMinutes;
  final int lossPer10Min;
  final double loss;
  final String lossLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Attention after session',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: palette.muted,
            fontSize: AppSizes.font(12, min: 11, max: 13),
          ),
        ),
        AppSizes.gapH8,
        Directionality(
          textDirection: TextDirection.ltr,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _SpendAttentionPreviewValue(
                  value: '$currentAttention',
                  color: isDark
                      ? AppColors.surfacePanelDarkForeground
                      : AppColors.surfacePanelLightForeground,
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSizes.s10),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: palette.muted,
                    size: AppSizes.scale(20),
                  ),
                ),
                _SpendAttentionPreviewValue(
                  value: '$estimatedAfter',
                  color: loss > 0 ? palette.danger : palette.zoneDeepFocus,
                ),
              ],
            ),
          ),
        ),
        AppSizes.gapH6,
        Text(
          '$durationMinutes min × $lossPer10Min% per 10 min = −$lossLabel',
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: palette.muted,
            fontSize: AppSizes.font(12, min: 11, max: 13),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SpendOptionChip extends StatelessWidget {
  const _SpendOptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
    this.onDelete,
    this.deleting = false,
    this.dashed = false,
    this.expanded = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;
  final VoidCallback? onDelete;
  final bool deleting;
  final bool dashed;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final Color background;
    final Color border;
    final Color foreground;
    if (dashed && !selected) {
      background = palette.surface.withValues(alpha: 0);
      border = palette.chipSelectedBorder;
      foreground = palette.chipSelectedText;
    } else {
      background = selected
          ? palette.chipSelectedBackground
          : palette.chipBackground;
      border = selected ? palette.chipSelectedBorder : palette.chipBorder;
      foreground = selected ? palette.chipSelectedText : palette.chipText;
    }
    final radius = BorderRadius.circular(AppSizes.radiusPill);

    final textWidget = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: expanded ? TextAlign.center : TextAlign.start,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: foreground,
        fontSize: AppSizes.font(11, min: 10, max: 12),
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        height: 1.2,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    final chipBody = CustomPaint(
      foregroundPainter: dashed && !selected
          ? _SpendDashedPillBorderPainter(color: border)
          : null,
      child: Container(
        constraints: BoxConstraints(
          minHeight: AppSizes.scale(expanded ? 38 : 36),
        ),
        padding: EdgeInsets.only(
          left: expanded ? AppSizes.s6 : AppSizes.s14,
          right: expanded
              ? AppSizes.s6
              : onDelete != null
              ? AppSizes.s8
              : AppSizes.s14,
          top: AppSizes.s8,
          bottom: AppSizes.s8,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: radius,
          border: dashed && !selected ? null : Border.all(color: border),
        ),
        alignment: expanded ? Alignment.center : null,
        child: expanded
            ? FittedBox(fit: BoxFit.scaleDown, child: textWidget)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leading != null) ...[
                    IconTheme(
                      data: IconThemeData(color: foreground, size: 13),
                      child: leading!,
                    ),
                    AppSizes.gapW4,
                  ],
                  Flexible(child: textWidget),
                  if (onDelete != null) ...[
                    SizedBox(width: AppSizes.s6),
                    Semantics(
                      button: true,
                      label: 'Delete $label',
                      child: InkResponse(
                        onTap: deleting ? null : onDelete,
                        radius: AppSizes.s14,
                        child: Padding(
                          padding: EdgeInsets.all(AppSizes.scale(2)),
                          child: deleting
                              ? SizedBox(
                                  width: AppSizes.scale(13),
                                  height: AppSizes.scale(13),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.6,
                                    color: palette.danger,
                                  ),
                                )
                              : Icon(
                                  Icons.close_rounded,
                                  size: AppSizes.s14,
                                  color: selected
                                      ? foreground.withValues(alpha: 0.85)
                                      : palette.muted,
                                ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: palette.surface.withValues(alpha: 0),
        borderRadius: radius,
        child: InkWell(
          onTap: deleting ? null : onTap,
          borderRadius: radius,
          child: chipBody,
        ),
      ),
    );
  }
}

class _SpendDashedPillBorderPainter extends CustomPainter {
  const _SpendDashedPillBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 1.0;
    const dashLength = 4.0;
    const dashGap = 3.0;
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      math.max(0, size.width - strokeWidth).toDouble(),
      math.max(0, size.height - strokeWidth).toDouble(),
    );
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dashLength, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashLength + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SpendDashedPillBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _SpendAttentionPreviewValue extends StatelessWidget {
  const _SpendAttentionPreviewValue({required this.value, required this.color});

  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    value,
    textDirection: TextDirection.ltr,
    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
      color: color,
      fontSize: AppSizes.font(28, min: 26, max: 32),
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}
