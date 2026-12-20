import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/task_model.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/features/plan/presentation/controllers/plan_controller.dart';
import 'package:life_game/features/plan/presentation/screens/add_goal_sheet.dart';
import 'package:life_game/features/plan/presentation/screens/goal_complete_overlay.dart';
import 'package:life_game/features/plan/presentation/widgets/add_task_sheet.dart';
import 'package:life_game/features/plan/presentation/widgets/plan_editorial_banner.dart';

class GoalScreen extends StatelessWidget {
  const GoalScreen({required this.goalId, super.key});
  final String goalId;

  Future<void> _openAddTask(BuildContext context, GoalModel goal) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => AppBottomSheetSafeArea(
        child: AddTaskSheet(goal: goal),
      ),
    );
  }

  Future<void> _editGoal(BuildContext context, GoalModel goal) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => AppBottomSheetSafeArea(
        child: AddGoalSheet(goal: goal),
      ),
    );
  }

  Future<void> _deleteGoal(BuildContext context, GoalModel goal) async {
    final strings = AppStrings.instance;
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.planDeleteGoal),
        content: Text(strings.planDeleteGoalConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.back),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<PlanController>().deleteGoal(goal.id);
      if (context.mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _toggleTask(
    BuildContext context,
    TaskModel task,
    bool done,
  ) async {
    try {
      final event = await context.read<PlanController>().setTaskDone(
        taskId: task.id,
        done: done,
      );
      if (event != null && context.mounted) {
        await GoalCompleteOverlay.show(context, event);
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _deleteTask(BuildContext context, TaskModel task) async {
    final controller = context.read<PlanController>();
    final strings = AppStrings.instance;
    try {
      if (task.repeatDaily && task.seriesId != null) {
        final choice = await showDialog<String>(
          context: context,
          useRootNavigator: false,
          builder: (dialogContext) => AlertDialog(
            title: Text(strings.delete),
            content: Text(strings.planTaskDeleteSeriesConfirm),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(strings.back),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop('day'),
                child: Text(strings.planTaskDeleteThisDay),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop('series'),
                child: Text(strings.planTaskDeleteSeries),
              ),
            ],
          ),
        );
        if (!context.mounted || choice == null) return;
        final event = await controller.deleteTask(
          taskId: task.id,
          deleteUnfinishedSeries: choice == 'series',
        );
        if (event != null && context.mounted) {
          await GoalCompleteOverlay.show(context, event);
        }
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        useRootNavigator: false,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.delete),
          content: Text(strings.planTaskDeleteConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(strings.back),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(strings.delete),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
      final event = await controller.deleteTask(taskId: task.id);
      if (event != null && context.mounted) {
        await GoalCompleteOverlay.show(context, event);
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<PlanController>();
    final goal = controller.goalById(goalId);
    final strings = AppStrings.instance;
    final p = context.palette;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final metricAspectRatio = (2.15 / textScale.clamp(1.0, 1.6))
        .clamp(1.65, 2.85)
        .toDouble();

    if (goal == null) {
      return Scaffold(
        backgroundColor: p.background,
        appBar: AppBar(
          backgroundColor: p.background,
          surfaceTintColor: Colors.transparent,
        ),
        body: Center(child: Text(strings.planNoGoals)),
      );
    }

    final progress = controller.progressFor(goal.id);
    final todayTasks = controller.tasksForToday(goal.id);
    final completed = goal.isCompleted;

    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: AppContentWidth(
          maxWidth: 480,
          child: Column(
            children: [
              _GoalHeader(
                title: goal.name,
                onBack: () => Navigator.of(context).maybePop(),
                onEdit: () => _editGoal(context, goal),
                onDelete: () => _deleteGoal(context, goal),
              ),
              Divider(height: 1, thickness: 1, color: p.outline),
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        AppSizes.s12,
                        AppSizes.scale(9),
                        AppSizes.s12,
                        AppSizes.s24,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          PlanEditorialBanner(
                            eyebrow: completed
                                ? 'MILESTONE ACHIEVED'
                                : 'GOAL IN PROGRESS',
                            title: goal.name,
                            supportingLine: goal.description.trim().isNotEmpty
                                ? goal.description.trim()
                                : 'A clear path from intention to achievement',
                          ),
                          AppSizes.gapH12,
                          Center(
                            child: LevelRing(
                              value: progress.progress,
                              size: AppSizes.scale(112),
                              strokeWidth: AppSizes.scale(12),
                              color: p.gold,
                              trackColor: p.outline,
                              showGlow: false,
                              child: Text(
                                '${(progress.progress * 100).round()}%',
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(
                                      fontSize: AppSizes.scale(28),
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ),
                          AppSizes.gapH8,
                          Text(
                            strings.planTaskCount(
                              progress.completedTasks,
                              progress.totalTasks,
                            ),
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: p.muted),
                          ),
                          AppSizes.gapH12,
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisSpacing: AppSizes.s8,
                            mainAxisSpacing: AppSizes.s8,
                            childAspectRatio: metricAspectRatio,
                            children: [
                              _MetricTile(
                                label: strings.planCompletedTasks,
                                value: progress.completedTasks.toString(),
                              ),
                              _MetricTile(
                                label: strings.planRemainingTasks,
                                value: progress.remainingTasks.toString(),
                              ),
                              _MetricTile(
                                label: strings.planTimeLeft,
                                value: controller.timeLeftFor(goal).toString(),
                              ),
                              _MetricTile(
                                label: strings.planGoalLevel,
                                value: progress.level.toString(),
                              ),
                            ],
                          ),
                          if (progress.cancelledTasks > 0) ...[
                            AppSizes.gapH8,
                            Text(
                              strings.planCancelledTasks(progress.cancelledTasks),
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: p.muted),
                            ),
                          ],
                          AppSizes.gapH16,
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  strings.planTasksToday,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                        color: p.muted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                              if (!completed && controller.canScheduleTask(goal))
                                IconButton(
                                  tooltip: strings.planAddTask,
                                  onPressed: () => _openAddTask(context, goal),
                                  icon: Icon(
                                    Icons.add,
                                    size: AppSizes.scale(21),
                                    color: p.gold,
                                  ),
                                ),
                            ],
                          ),
                          AppSizes.gapH4,
                          if (!completed && !controller.canScheduleTask(goal))
                            AppCard(
                              radius: AppSizes.scale(16),
                              backgroundColor: p.surface,
                              borderColor: p.outline,
                              child: Text(
                                strings.planNoFutureTasks,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: p.muted),
                              ),
                            ),
                          if (todayTasks.isEmpty)
                            AppCard(
                              radius: AppSizes.scale(16),
                              backgroundColor: p.surface,
                              borderColor: p.outline,
                              child: Text(
                                completed
                                    ? strings.planCompleted
                                    : strings.planNoTasksToday,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: p.muted),
                              ),
                            )
                          else
                            ...todayTasks.map(
                              (task) => Padding(
                                padding: EdgeInsets.only(bottom: AppSizes.s8),
                                child: _TaskTile(
                                  task: task,
                                  enabled: !completed,
                                  onChanged: (value) =>
                                      _toggleTask(context, task, value),
                                  onDelete: completed || task.done
                                      ? null
                                      : () => _deleteTask(context, task),
                                ),
                              ),
                            ),
                          if (!completed) ...[
                            AppSizes.gapH8,
                            Text(
                              'Complete this goal to earn an Achievement Badge.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: p.muted,
                                    fontSize: AppSizes.scale(12),
                                  ),
                            ),
                          ],
                          if (completed) ...[
                            AppSizes.gapH8,
                            AppCard(
                              radius: AppSizes.scale(16),
                              backgroundColor: p.surface,
                              borderColor: p.outline,
                              child: Row(
                                children: [
                                  Icon(Icons.verified, color: p.gold),
                                  AppSizes.gapW8,
                                  Expanded(
                                    child: Text(strings.planAchievementBadge),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalHeader extends StatelessWidget {
  const _GoalHeader({
    required this.title,
    required this.onBack,
    required this.onEdit,
    required this.onDelete,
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
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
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

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});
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

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    required this.task,
    required this.enabled,
    required this.onChanged,
    required this.onDelete,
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
                          decoration:
                              task.done ? TextDecoration.lineThrough : null,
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