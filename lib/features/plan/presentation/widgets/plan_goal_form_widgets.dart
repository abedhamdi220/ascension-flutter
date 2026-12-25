import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/enums/priority_enum.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';

class PlanDateField extends StatelessWidget {
  const PlanDateField({
    required this.label,
    required this.value,
    required this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.scale(12)),
      child: InputDecorator(
        decoration: planInputDecoration(
          context,
          labelText: label,
          suffixIcon: Icon(
            Icons.calendar_month,
            size: AppSizes.scale(18),
            color: palette.muted,
          ),
        ),
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(fontSize: AppSizes.font(13, min: 12, max: 14)),
        ),
      ),
    );
  }
}

InputDecoration planInputDecoration(
  BuildContext context, {
  String? hintText,
  String? labelText,
  Widget? suffixIcon,
  bool alignLabelWithHint = false,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final fill = isDark
      ? AppColors.darkInputFill
      : AppColors.focusButtonLightSecondaryBackground;
  final border = isDark
      ? AppColors.skillSessionRingTrack
      : AppColors.navigationLightBorder;
  final palette = context.palette;
  final shape = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppSizes.scale(12)),
    borderSide: BorderSide(color: border),
  );

  return InputDecoration(
    hintText: hintText,
    labelText: labelText,
    suffixIcon: suffixIcon,
    alignLabelWithHint: alignLabelWithHint,
    filled: true,
    fillColor: fill,
    isDense: true,
    contentPadding: EdgeInsets.all(AppSizes.scale(12)),
    hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: palette.muted,
      fontSize: AppSizes.font(13, min: 12, max: 14),
    ),
    labelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
      color: palette.muted,
      fontSize: AppSizes.font(11, min: 10, max: 12),
    ),
    border: shape,
    enabledBorder: shape,
    focusedBorder: shape.copyWith(
      borderSide: BorderSide(color: palette.gold, width: AppSizes.scale(1.5)),
    ),
    errorBorder: shape.copyWith(
      borderSide: BorderSide(color: Theme.of(context).colorScheme.error),
    ),
    focusedErrorBorder: shape.copyWith(
      borderSide: BorderSide(
        color: Theme.of(context).colorScheme.error,
        width: AppSizes.scale(1.5),
      ),
    ),
  );
}

class PlanCategoryChip extends StatelessWidget {
  const PlanCategoryChip({
    required this.value,
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String value;
  final String label;
  final bool selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => PlanEditorialChip(
    label: label,
    selected: selected,
    onTap: () => onTap(value),
  );
}

class PlanPriorityChip extends StatelessWidget {
  const PlanPriorityChip({
    required this.priority,
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final PriorityEnum priority;
  final String label;
  final bool selected;
  final ValueChanged<PriorityEnum> onTap;

  @override
  Widget build(BuildContext context) => PlanEditorialChip(
    label: label,
    selected: selected,
    expand: true,
    onTap: () => onTap(priority),
  );
}

class PlanEditorialChip extends StatelessWidget {
  const PlanEditorialChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.expand = false,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = context.palette;
    final background = palette.chipBackground;
    final border = selected
        ? (isDark
              ? AppColors.businessCtaDarkBorder
              : AppColors.businessCtaLightBorder)
        : palette.chipBorder;
    final foreground = selected
        ? (isDark
              ? AppColors.skillSessionEndText
              : AppColors.focusButtonLightText)
        : palette.chipText;
    final radius = BorderRadius.circular(AppSizes.radiusPill);

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? null : background,
          gradient: selected ? palette.goldGradient : null,
          borderRadius: radius,
          border: Border.all(color: border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            width: expand ? double.infinity : null,
            constraints: BoxConstraints(minHeight: AppSizes.scale(36)),
            padding: EdgeInsets.symmetric(
              horizontal: expand ? AppSizes.scale(8) : AppSizes.scale(14),
              vertical: AppSizes.scale(8),
            ),
            alignment: expand ? Alignment.center : null,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: foreground,
                fontSize: AppSizes.font(12, min: 11, max: 13),
                height: 1.1,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
