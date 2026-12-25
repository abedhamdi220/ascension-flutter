import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/enums/priority_enum.dart';
import 'package:life_game/core/enums/request_status_enum.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_progress_bar.dart';
import 'package:life_game/core/widgets/empty_state.dart';
import 'package:life_game/features/plan/presentation/controllers/plan_controller.dart';
import 'package:life_game/features/plan/presentation/screens/add_goal_sheet.dart';
import 'package:life_game/features/plan/presentation/screens/goal_screen.dart';
import 'package:life_game/features/plan/presentation/widgets/plan_add_goal_fab.dart';
import 'package:life_game/features/plan/presentation/widgets/plan_hero.dart';
import 'package:life_game/features/plan/presentation/widgets/plan_priority_badge.dart';

class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  Future<void> _openAddGoal(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      clipBehavior: Clip.antiAlias,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.scale(28)),
        ),
      ),
      builder: (_) => const AppBottomSheetSafeArea(child: AddGoalSheet()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<PlanController>();
    final strings = AppStrings.instance;
    final p = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final compactCardLayout =
        MediaQuery.sizeOf(context).width < 360 || textScale >= 1.5;
    final goalCardBackground = p.cardBackground;
    final goalCardBorder = p.cardBorder;
    final isEmpty = controller.status == RequestStatusEnum.empty;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(strings.tabPlan),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: isEmpty
          ? null
          : Transform.translate(
              // Scaffold supplies a fixed 16px default FAB margin. Compensate for
              // AppSizes scaling so the visual inset follows the responsive design.
              offset: Offset(AppSizes.s16 - 16, 0),
              child: Padding(
                padding: EdgeInsets.only(bottom: AppSizes.s24 - 16),
                child: PlanAddGoalFab(
                  label: strings.planAddGoal,
                  onPressed: () => _openAddGoal(context),
                ),
              ),
            ),
      body: SafeArea(
        child: AppContentWidth(
          maxWidth: 480,
          child: RefreshIndicator(
            onRefresh: controller.refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AppSizes.s16,
                    AppSizes.s12,
                    AppSizes.s16,
                    0,
                  ),
                  sliver: const SliverToBoxAdapter(child: PlanHero()),
                ),
                if (controller.status == RequestStatusEnum.failure)
                  SliverPadding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      AppSizes.s16,
                      AppSizes.s12,
                      AppSizes.s16,
                      AppSizes.s80,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: AppCard(
                        borderColor: p.danger,
                        child: Column(
                          children: [
                            Text(strings.async_errorTitle),
                            AppSizes.gapH8,
                            Text(
                              controller.loadError?.toString() ??
                                  strings.async_errorBody,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            AppSizes.gapH8,
                            OutlinedButton(
                              onPressed: controller.refresh,
                              child: Text(strings.async_retry),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (isEmpty)
                  SliverPadding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      AppSizes.s16,
                      AppSizes.s12,
                      AppSizes.s16,
                      AppSizes.s80,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: EmptyState(
                        title: strings.planNoGoals,
                        message: strings.planNoGoalsBody,
                        iconWidget: Icon(
                          Icons.flag_outlined,
                          size: AppSizes.iconXL,
                          color: p.gold,
                        ),
                        actionLabel: strings.planAddGoal,
                        onAction: () => _openAddGoal(context),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      AppSizes.s16,
                      AppSizes.s12,
                      AppSizes.s16,
                      AppSizes.s80,
                    ),
                    sliver: SliverList.builder(
                      itemCount: controller.goals.length,
                      itemBuilder: (context, index) {
                        final goal = controller.goals[index];
                        final progress = controller.progressFor(goal.id);
                        final priority = PriorityEnum.fromKey(goal.priorityKey);
                        final isCompleted = goal.isCompleted;
                        return Padding(
                          padding: EdgeInsets.only(bottom: AppSizes.s12),
                          child: AppCard(
                            backgroundColor: goalCardBackground,
                            borderColor: goalCardBorder,
                            radius: AppSizes.scale(16),
                            padding: EdgeInsets.all(AppSizes.s16),
                            onTap: () => Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => GoalScreen(goalId: goal.id),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (compactCardLayout) ...[
                                  Text(
                                    goal.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontSize: AppSizes.font(
                                            15,
                                            min: 14,
                                            max: 16,
                                          ),
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  SizedBox(height: AppSizes.scale(4)),
                                  PlanPriorityBadge(
                                    label: isCompleted
                                        ? strings.planCompleted
                                        : _priorityLabel(priority, strings),
                                  ),
                                ] else
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          goal.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontSize: AppSizes.font(
                                                  15,
                                                  min: 14,
                                                  max: 16,
                                                ),
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                      AppSizes.gapW8,
                                      PlanPriorityBadge(
                                        label: isCompleted
                                            ? strings.planCompleted
                                            : _priorityLabel(priority, strings),
                                      ),
                                    ],
                                  ),
                                SizedBox(height: AppSizes.scale(5)),
                                AppProgressBar(
                                  value: progress.progress,
                                  height: AppSizes.scale(5),
                                  trackColor: isDark
                                      ? AppColors.planDarkBorder
                                      : AppColors.businessProgressLightTrack,
                                  gradient: const LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      AppColors.businessProgressStart,
                                      AppColors.businessProgressEnd,
                                    ],
                                  ),
                                ),
                                SizedBox(height: AppSizes.scale(6)),
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final stackMeta = compactCardLayout ||
                                        constraints.maxWidth < 300;
                                    final taskCount = Text(
                                      strings.planTaskCount(
                                        progress.completedTasks,
                                        progress.totalTasks,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontSize: AppSizes.font(
                                              12,
                                              min: 11,
                                              max: 12,
                                            ),
                                            color: p.muted,
                                          ),
                                    );
                                    final daysRemaining = Text(
                                      strings.planDaysRemaining(
                                        controller.timeLeftFor(goal),
                                      ),
                                      textAlign: TextAlign.start,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontSize: AppSizes.font(
                                              12,
                                              min: 11,
                                              max: 12,
                                            ),
                                            color: p.muted,
                                          ),
                                    );
                                    final level = Text(
                                      strings.planGoalLevelShort(
                                        progress.level,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                            fontSize: AppSizes.font(
                                              12,
                                              min: 11,
                                              max: 12,
                                            ),
                                            color: p.gold,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    );

                                    if (stackMeta) {
                                      return Wrap(
                                        spacing: AppSizes.s12,
                                        runSpacing: AppSizes.s4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          taskCount,
                                          daysRemaining,
                                          level,
                                        ],
                                      );
                                    }

                                    return Row(
                                      children: [
                                        Expanded(child: taskCount),
                                        Expanded(
                                          child: Align(
                                            alignment: Alignment.center,
                                            child: daysRemaining,
                                          ),
                                        ),
                                        level,
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _priorityLabel(PriorityEnum priority, AppStrings strings) =>
      switch (priority) {
        PriorityEnum.low => strings.planLow,
        PriorityEnum.medium => strings.planMedium,
        PriorityEnum.high => strings.planHigh,
      };
}
