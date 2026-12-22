import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';

class GoalMetricTile extends StatelessWidget {
  const GoalMetricTile({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => AppCard(
    radius: AppSizes.scale(16),
    backgroundColor: context.palette.surface,
    borderColor: context.palette.outline,
    padding: EdgeInsets.all(AppSizes.s10),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: context.palette.muted,
              fontSize: AppSizes.scale(11),
            ),
          ),
          AppSizes.gapH4,
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: AppSizes.scale(18),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}
