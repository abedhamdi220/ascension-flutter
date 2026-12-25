import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/theme/app_theme.dart';

class BusinessOptionsMenu extends StatelessWidget {
  const BusinessOptionsMenu({
    required this.tooltip,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final String tooltip;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final buttonBg = isDark
        ? palette.cardBorder.withValues(alpha: 0.35)
        : palette.outline.withValues(alpha: 0.35);
    final buttonBorder = palette.cardBorder;
    final menuBg = palette.cardBackground;
    final iconColor = palette.onSurface.withValues(alpha: 0.85);
    final destructiveColor = Theme.of(context).colorScheme.error;

    return PopupMenuButton<String>(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      elevation: 6,
      color: menuBg,
      offset: Offset(0, AppSizes.scale(38)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.scale(12)),
        side: BorderSide(color: buttonBorder),
      ),
      onSelected: (value) {
        if (value == 'edit') {
          onEdit();
        } else if (value == 'delete') {
          onDelete();
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          value: 'edit',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.edit_outlined,
                size: AppSizes.scale(18),
                color: iconColor,
              ),
              SizedBox(width: AppSizes.scale(10)),
              Flexible(
                child: Text(
                  strings.businessEditProject,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: palette.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'delete',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.delete_outline_rounded,
                size: AppSizes.scale(18),
                color: destructiveColor,
              ),
              SizedBox(width: AppSizes.scale(10)),
              Flexible(
                child: Text(
                  strings.businessDeleteProject,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: destructiveColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        width: AppSizes.scale(34),
        height: AppSizes.scale(34),
        decoration: BoxDecoration(
          color: buttonBg,
          borderRadius: BorderRadius.circular(AppSizes.scale(10)),
          border: Border.all(color: buttonBorder),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.more_vert_rounded,
          size: AppSizes.scale(18),
          color: iconColor,
        ),
      ),
    );
  }
}
