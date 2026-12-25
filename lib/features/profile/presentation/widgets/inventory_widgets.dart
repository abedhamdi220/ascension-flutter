import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';

class InventoryEmblem extends StatelessWidget {
  const InventoryEmblem({
    super.key,
    required this.child,
    required this.selected,
    required this.unlocked,
  });

  final Widget child;
  final bool selected;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark
        ? AppColors.skillTreeNodeIconBackground
        : AppColors.professionSkillLightIconBackground;
    final selectedBorder = context.palette.chipSelectedBorder;
    final idleBorder = isDark
        ? AppColors.skillTreeNodeDarkBorder
        : AppColors.skillTreeNodeLightBorder;
    return Container(
      width: AppSizes.scale(62),
      height: AppSizes.scale(62),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bgColor,
        border: Border.all(
          color: selected ? selectedBorder : idleBorder,
          width: selected ? AppSizes.borderWidthStrong : AppSizes.borderWidth,
        ),
      ),
      alignment: Alignment.center,
      child: Opacity(opacity: unlocked ? 1 : 0.30, child: child),
    );
  }
}

class InventoryTabButton extends StatelessWidget {
  const InventoryTabButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  }) : enabled = true;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
        ? (context.palette.chipSelectedBackground)
        : (context.palette.chipBackground);
    final borderColor = selected
        ? (context.palette.chipSelectedBorder)
        : (context.palette.chipBorder);
    final fgColor = selected
        ? (context.palette.chipSelectedText)
        : (context.palette.chipText);

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          border: Border.all(color: borderColor, width: AppSizes.borderWidth),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSizes.s14,
              vertical: AppSizes.s8,
            ),
            child: Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: enabled ? fgColor : AppColors.focusMutedDark,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DeferredInventoryTab extends StatelessWidget {
  const DeferredInventoryTab({
    super.key,
    required this.label,
    required this.status,
  });

  final String label;
  final String status;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = context.palette.cardBackground;
    final borderColor = context.palette.cardBorder;
    final mutedColor = isDark
        ? AppColors.focusMutedDark
        : AppColors.focusMutedLight;
    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSizes.s10,
        AppSizes.s4,
        AppSizes.s10,
        AppSizes.s4,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        '$label · $status',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: mutedColor),
      ),
    );
  }
}
