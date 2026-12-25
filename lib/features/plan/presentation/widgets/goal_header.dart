import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';

class GoalHeader extends StatelessWidget {
  const GoalHeader({
    required this.title,
    required this.onBack,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final palette = context.palette;
    final theme = Theme.of(context);
    final destructiveColor = theme.colorScheme.error;
    return SizedBox(
      height: 56,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSizes.s4),
        child: Row(
          children: [
            IconButton(
              tooltip: strings.back,
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back),
            ),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.only(end: AppSizes.s4),
              child: AppSvgIcon(
                AppAssets.iconBookOpen,
                size: AppSizes.scale(24),
                semanticsLabel: 'Goal',
              ),
            ),
            PopupMenuButton<String>(
              tooltip: strings.planGoalOptions,
              position: PopupMenuPosition.under,
              offset: Offset(0, AppSizes.s4),
              icon: Icon(
                Icons.more_vert_rounded,
                color: palette.onSurface.withValues(alpha: 0.85),
              ),
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (_) => [
                PopupMenuItem<String>(
                  value: 'edit',
                  height: AppSizes.scale(44),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.edit_outlined,
                        size: AppSizes.scale(18),
                        color: palette.onSurface.withValues(alpha: 0.85),
                      ),
                      SizedBox(width: AppSizes.scale(10)),
                      Flexible(
                        child: Text(
                          strings.planEditGoal,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: palette.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuDivider(height: AppSizes.s8),
                PopupMenuItem<String>(
                  value: 'delete',
                  height: AppSizes.scale(44),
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
                          strings.planDeleteGoal,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: destructiveColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
