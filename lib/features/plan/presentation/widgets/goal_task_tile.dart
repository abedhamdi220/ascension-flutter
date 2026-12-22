import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/models/task_model.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';

class GoalTaskTile extends StatelessWidget {
  const GoalTaskTile({
    required this.task,
    required this.enabled,
    required this.onChanged,
    required this.onDelete,
    super.key,
  });

  final TaskModel task;
  final bool enabled;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final dateLabel = task.repeatDaily && task.seriesId != null
        ? 'Daily'
        : DateFormat('EEE, MMM d', 'en').format(DayKey.parse(task.dayKey));

    return Semantics(
      customSemanticsActions: onDelete == null
          ? null
          : <CustomSemanticsAction, VoidCallback>{
              CustomSemanticsAction(label: AppStrings.instance.delete):
                  onDelete!,
            },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: onDelete,
        child: AppCard(
          radius: AppSizes.scale(16),
          backgroundColor: palette.surface,
          borderColor: palette.outline,
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSizes.s8,
            AppSizes.s4,
            AppSizes.s12,
            AppSizes.s4,
          ),
          child: Row(
            children: [
              SizedBox(
                width: AppSizes.minimumInteractiveDimension,
                height: AppSizes.minimumInteractiveDimension,
                child: IconButton(
                  tooltip: task.done ? 'Mark incomplete' : 'Mark complete',
                  onPressed: enabled ? () => onChanged(!task.done) : null,
                  padding: EdgeInsets.zero,
                  icon: Container(
                    width: AppSizes.scale(24),
                    height: AppSizes.scale(24),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: task.done ? palette.gold : Colors.transparent,
                      border: Border.all(
                        color: task.done ? palette.gold : palette.muted,
                        width: AppSizes.scale(1.5),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: task.done
                        ? Icon(
                            Icons.check,
                            size: AppSizes.scale(15),
                            color: palette.onPrimary,
                          )
                        : null,
                  ),
                ),
              ),
              AppSizes.gapW8,
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSizes.s8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          decoration: task.done
                              ? TextDecoration.lineThrough
                              : null,
                          color: task.done ? palette.muted : palette.onSurface,
                        ),
                      ),
                      SizedBox(height: AppSizes.scale(2)),
                      Text(
                        dateLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: palette.muted,
                          fontSize: AppSizes.scale(11),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
