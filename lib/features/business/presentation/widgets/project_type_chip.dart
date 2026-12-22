import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';

class ProjectTypeChip extends StatelessWidget {
  const ProjectTypeChip({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: AppSizes.s10,
        vertical: AppSizes.scale(5),
      ),
      decoration: BoxDecoration(
        color: palette.outline.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 9),
      ),
    );
  }
}
