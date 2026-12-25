import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/enums/request_status_enum.dart';
import 'package:life_game/core/models/project_model.dart';
import 'package:life_game/core/theme/app_font_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/empty_state.dart';
import 'package:life_game/features/business/presentation/controllers/business_controller.dart';
import 'package:life_game/features/business/presentation/screens/project_screen.dart';
import 'package:life_game/features/business/presentation/utils/business_formatters.dart';
import 'package:life_game/features/business/presentation/widgets/add_project_fab.dart';
import 'package:life_game/features/business/presentation/widgets/add_project_sheet.dart';
import 'package:life_game/features/business/presentation/widgets/business_metric_card.dart';
import 'package:life_game/features/business/presentation/widgets/business_options_menu.dart';
import 'package:life_game/features/business/presentation/widgets/business_visual_card.dart';
import 'package:life_game/features/business/presentation/widgets/project_type_chip.dart';

class BusinessScreen extends StatelessWidget {
  const BusinessScreen({super.key});

  Future<void> _openAddProject(BuildContext context) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: false,
      useSafeArea: true,
      showDragHandle: false, // The sheet content renders its own handle.
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.s28)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (_) => const AppBottomSheetSafeArea(child: AddProjectSheet()),
    );
  }

  Future<void> _editProject(BuildContext context, ProjectModel project) async {
    final strings = AppStrings.instance;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: false,
      useSafeArea: true,
      showDragHandle: false, // The sheet content renders its own handle.
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.s28)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (_) =>
          AppBottomSheetSafeArea(child: AddProjectSheet(project: project)),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.businessProjectUpdated)));
    }
  }

  Future<void> _deleteProject(
    BuildContext context,
    ProjectModel project,
    int transactionCount,
  ) async {
    final strings = AppStrings.instance;
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.businessConfirmDelete),
        content: Text(
          strings.businessDeleteProjectConfirm(project.name, transactionCount),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.businessCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(strings.businessDelete),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await context.read<BusinessController>().deleteProject(project.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.businessProjectDeleted)));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.saveFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BusinessController>();
    final summary = controller.summary;
    final palette = context.palette;
    final strings = AppStrings.instance;
    final panelBackground = palette.cardBackground;
    final panelBorder = palette.cardBorder;
    // Use the effective scale at the metric value's actual font size. This
    // also behaves correctly with nonlinear accessibility TextScaler curves.
    final textScaler = MediaQuery.textScalerOf(context);
    final metricTextScale =
        (textScaler.scale(AppFontSizes.businessMetricValue) /
                AppFontSizes.businessMetricValue)
            .clamp(1.0, 2.0)
            .toDouble();
    final metricAspectRatio = (2.35 / metricTextScale)
        .clamp(1.0, 2.35)
        .toDouble();

    final isEmpty = controller.status == RequestStatusEnum.empty;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(strings.tabBusiness),
        actions: [
          Padding(
            padding: EdgeInsetsDirectional.only(end: AppSizes.s16),
            child: AppSvgIcon(
              AppAssets.iconBusiness,
              size: AppSizes.scale(24),
              color: palette.onSurface,
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: isEmpty
          ? null
          : AddProjectFab(
              label: strings.businessAddProject,
              onPressed: () => _openAddProject(context),
            ),
      body: ColoredBox(
        color: palette.background,
        child: SafeArea(
          child: AppContentWidth(
            maxWidth: 480,
            child: RefreshIndicator(
              onRefresh: controller.refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsetsDirectional.fromSTEB(
                  AppSizes.s16,
                  AppSizes.s12,
                  AppSizes.s16,
                  AppSizes.s80,
                ),
                children: [
                  const BusinessVisualCard(
                    eyebrow: 'BUSINESS OVERVIEW',
                    title: 'Build with intention',
                    subtitle: 'Revenue · expenses · sustainable progress',
                    useArtworkBackground: false,
                  ),
                  AppSizes.gapH12,
                  if (controller.status != RequestStatusEnum.failure) ...[
                    AppCard(
                      backgroundColor: panelBackground,
                      borderColor: panelBorder,
                      radius: AppSizes.scale(16),
                      padding: EdgeInsets.all(AppSizes.s16),
                      child: Column(
                        children: [
                          Text(
                            strings.businessTotalBalance,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: palette.muted),
                          ),
                          AppSizes.gapH4,
                          SizedBox(
                            width: double.infinity,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                BusinessFormatters.money(
                                  summary.totalBalanceCents,
                                ),
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontSize: AppFontSizes.businessAmount,
                                      color: palette.moneyAccent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                textDirection: TextDirection.ltr,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppSizes.gapH12,
                    Directionality(
                      // Keep the reference metric sequence in explicit LTR
                      // order so the first metric occupies the left column.
                      textDirection: TextDirection.ltr,
                      child: GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: AppSizes.s8,
                        mainAxisSpacing: AppSizes.s8,
                        childAspectRatio: metricAspectRatio,
                        children: [
                          BusinessMetricCard(
                            title: strings.businessTotalProjects,
                            value: BusinessFormatters.count(
                              summary.totalProjects,
                            ),
                            backgroundColor: panelBackground,
                            borderColor: panelBorder,
                            radius: AppSizes.scale(16),
                          ),
                          BusinessMetricCard(
                            title: strings.businessLevel,
                            value: summary.businessLevel.toString(),
                            backgroundColor: panelBackground,
                            borderColor: panelBorder,
                            radius: AppSizes.scale(16),
                          ),
                          BusinessMetricCard(
                            title: strings.businessTotalRevenue,
                            value: BusinessFormatters.money(
                              summary.totalRevenueCents,
                            ),
                            valueIsMoney: true,
                            backgroundColor: panelBackground,
                            borderColor: panelBorder,
                            radius: AppSizes.scale(16),
                          ),
                          BusinessMetricCard(
                            title: strings.businessTotalExpenses,
                            value: BusinessFormatters.money(
                              summary.totalExpensesCents,
                            ),
                            valueIsMoney: true,
                            backgroundColor: panelBackground,
                            borderColor: panelBorder,
                            radius: AppSizes.scale(16),
                          ),
                        ],
                      ),
                    ),
                    AppSizes.gapH12,
                  ],
                  if (controller.status == RequestStatusEnum.failure)
                    AppCard(
                      backgroundColor: panelBackground,
                      borderColor: palette.danger,
                      radius: AppSizes.scale(16),
                      child: Column(
                        children: [
                          Text(strings.async_errorTitle),
                          AppSizes.gapH8,
                          Text(
                            strings.async_errorBody,
                            style: Theme.of(context).textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                          AppSizes.gapH8,
                          OutlinedButton(
                            onPressed: controller.refresh,
                            child: Text(strings.async_retry),
                          ),
                        ],
                      ),
                    )
                  else if (controller.status == RequestStatusEnum.empty)
                    EmptyState(
                      title: strings.businessNoProjects,
                      message: strings.businessNoProjectsBody,
                      iconWidget: AppSvgIcon(
                        AppAssets.iconBusiness,
                        size: AppSizes.iconXL,
                        color: palette.moneyAccent,
                      ),
                      actionLabel: strings.businessAddProject,
                      onAction: () => _openAddProject(context),
                      backgroundColor: panelBackground,
                      borderColor: panelBorder,
                      radius: AppSizes.scale(16),
                    )
                  else
                    ...controller.projects.map((project) {
                      final metrics = controller.metricsFor(project.id);
                      if (metrics == null) return const SizedBox.shrink();
                      return Padding(
                        padding: EdgeInsets.only(bottom: AppSizes.s12),
                        child: AppCard(
                          backgroundColor: panelBackground,
                          borderColor: panelBorder,
                          radius: AppSizes.scale(16),
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ProjectScreen(projectId: project.id),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Text(
                                      project.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(fontSize: 15),
                                    ),
                                  ),
                                  AppSizes.gapW8,
                                  ProjectTypeChip(
                                    label:
                                        project.typeOrNull?.label ??
                                        'Unknown type',
                                  ),
                                  SizedBox(width: AppSizes.scale(6)),
                                  BusinessOptionsMenu(
                                    tooltip: strings.businessProjectOptions,
                                    onEdit: () =>
                                        _editProject(context, project),
                                    onDelete: () => _deleteProject(
                                      context,
                                      project,
                                      controller
                                          .transactionsFor(project.id)
                                          .length,
                                    ),
                                  ),
                                ],
                              ),
                              AppSizes.gapH8,
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Level ${metrics.levelNumber}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: palette.muted),
                                    ),
                                  ),
                                  AppSizes.gapW8,
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: Text(
                                        BusinessFormatters.money(
                                          metrics.balanceCents,
                                        ),
                                        maxLines: 1,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              color: palette.moneyAccent,
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                            ),
                                        textDirection: TextDirection.ltr,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
