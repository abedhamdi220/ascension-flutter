import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/enums/priority_enum.dart';
import 'package:life_game/core/enums/request_status_enum.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_asset_cover.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_progress_bar.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/empty_state.dart';
import 'package:life_game/features/plan/presentation/controllers/plan_controller.dart';
import 'package:life_game/features/plan/presentation/screens/add_goal_sheet.dart';
import 'package:life_game/features/plan/presentation/screens/goal_screen.dart';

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
    final goalCardBackground = isDark
        ? AppColors.editorialCardDarkBackground
        : AppColors.editorialCardLightBackground;
    final goalCardBorder = isDark
        ? AppColors.editorialCardDarkBorder
        : AppColors.editorialCardLightBorder;
    final isEmpty = controller.status == RequestStatusEnum.empty;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(strings.tabPlan),
        actions: [
          IconButton(
            onPressed: () => _openAddGoal(context),
            tooltip: strings.planAddGoal,
            icon: AppSvgIcon(
              AppAssets.iconPlus,
              size: AppSizes.scale(24),
              color: p.gold,
              semanticsLabel: strings.planAddGoal,
            ),
          ),
        ],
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
                child: _PlanAddGoalFab(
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
                        sliver: const SliverToBoxAdapter(
                          child: _PlanHero(),
                        ),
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
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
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
                                          _PriorityBadge(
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
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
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
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              strings.planDaysRemaining(
                                                controller.timeLeftFor(goal),
                                              ),
                                              textAlign: TextAlign.center,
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
                                            ),
                                          ),
                                          Text(
                                            strings.planGoalLevelShort(progress.level),
                                            maxLines: 1,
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
                                          ),
                                        ],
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

  String _priorityLabel(PriorityEnum priority, AppStrings strings) => switch (priority) {
    PriorityEnum.low => strings.planLow,
    PriorityEnum.medium => strings.planMedium,
    PriorityEnum.high => strings.planHigh,
  };
}

class _PlanAddGoalFab extends StatelessWidget {
  const _PlanAddGoalFab({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = isDark
        ? AppColors.skillSessionEndText
        : AppColors.planHeroDarkOverlayEnd;
    final radius = BorderRadius.circular(AppSizes.scale(28));

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.navigationDarkActive,
              AppColors.businessCtaDarkEnd,
            ],
          ),
          borderRadius: radius,
          border: Border.all(color: AppColors.businessCtaDarkBorder),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.38),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minimumInteractiveDimension,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: AppSizes.s20,
              vertical: AppSizes.scale(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, size: 20, color: foreground),
                AppSizes.gapW8,
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: foreground,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanHero extends StatelessWidget {
  const _PlanHero();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? AppColors.skillSessionRingTrack
        : AppColors.foundationBannerBorderLight;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSizes.scale(16)),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: AppAssetCover(
        assetPath: AppAssets.artworkSummit,
        height: AppSizes.scale(116),
        alignment: const Alignment(-0.32, 0),
        borderRadius: AppSizes.scale(16),
        imageOpacity: 0.86,
        imageColorFilter: const ColorFilter.matrix([
          0.884645, 0.168258, 0.016996, 0, -0.035,
          0.050046, 0.948311, 0.016996, 0, -0.035,
          0.050046, 0.168258, 0.851596, 0, -0.035,
          0, 0, 0, 1, 0,
        ]),
        overlayGradient: const LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          stops: [0, 0.44, 1],
          colors: [
            AppColors.foundationBannerOverlayStart,
            AppColors.foundationBannerOverlayMiddle,
            AppColors.foundationBannerOverlayEnd,
          ],
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSizes.scale(15),
            AppSizes.scale(13),
            AppSizes.scale(15),
            AppSizes.scale(13),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'PLAN · COMMIT · ACHIEVE',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.foundationBannerEyebrow,
                  fontSize: 8,
                  letterSpacing: 1.75,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: AppSizes.scale(5)),
              Text(
                'Turn goals into achievements',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.foundationBannerTitle,
                  fontFamily: Theme.of(context).textTheme.titleLarge?.fontFamily,
                  fontSize: AppSizes.font(17, min: 16, max: 17),
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: AppSizes.scale(4)),
              const Text(
                'One deliberate step at a time',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.foundationBannerSubtitle,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  const _PriorityBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? AppColors.planTaskDarkSurface
        : AppColors.planTaskLightSurface;
    final border = isDark
        ? AppColors.planTaskDarkBorder
        : AppColors.planTaskLightBorder;
    final foreground = isDark
        ? AppColors.planTaskDarkMuted
        : AppColors.planTaskLightMuted;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.scale(10),
        vertical: AppSizes.scale(5),
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: foreground,
          fontSize: AppSizes.scale(9),
          height: 1,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}