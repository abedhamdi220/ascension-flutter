import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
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
              tooltip: strings.planEditGoal,
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'edit', child: Text(strings.planEditGoal)),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(strings.planDeleteGoal),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
