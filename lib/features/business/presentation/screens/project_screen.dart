import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/theme/app_font_sizes.dart';
import 'package:life_game/core/enums/project_txn_type_enum.dart';
import 'package:life_game/core/enums/request_status_enum.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_progress_bar.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/business/presentation/controllers/business_controller.dart';
import 'package:life_game/features/business/presentation/utils/business_formatters.dart';
import 'package:life_game/features/business/presentation/widgets/transaction_sheet.dart';
import 'package:life_game/features/business/presentation/widgets/business_visual_card.dart';
import 'package:life_game/features/eye_break/presentation/screens/eye_break_overlay.dart';

class ProjectScreen extends StatefulWidget {
  const ProjectScreen({required this.projectId, super.key});

  final String projectId;

  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen> {
  late final ScreenTimeTracker _screenTimeTracker;
  late final ScreenTimeScope _screenTimeScope;
  bool _isTransactionSheetOpen = false;
  bool _isEyeBreakOpen = false;

  @override
  void initState() {
    super.initState();
    _screenTimeTracker = context.read<ScreenTimeTracker>();
    _screenTimeScope = _screenTimeTracker.watch(
      isActive:
          context.read<BusinessController>().projectById(widget.projectId) !=
          null,
      onBreakDue: () => unawaited(_runEyeBreak()),
    );
  }

  Future<void> _runEyeBreak() async {
    if (!mounted) {
      _screenTimeTracker.deferPendingBreak();
      return;
    }
    // A break can become due in the same frame that a transaction sheet is
    // requested. Leave it pending; re-activating the scope after the sheet
    // closes will dispatch the break to this route again.
    if (_isTransactionSheetOpen) {
      _screenTimeTracker.deferPendingBreak();
      return;
    }
    if (_isEyeBreakOpen) {
      _screenTimeTracker.deferPendingBreak();
      return;
    }

    final breakGeneration = _screenTimeTracker.breakGeneration;
    _isEyeBreakOpen = true;
    try {
      final returnLabel = context
              .read<BusinessController>()
              .projectById(widget.projectId)
              ?.name ??
          'your project';
      if (!_screenTimeTracker.isBreakCurrent(breakGeneration)) return;
      final overlayResult = await EyeBreakOverlay.show(
        context,
        returnLabel: returnLabel,
      );
      if (!_screenTimeTracker.isBreakCurrent(breakGeneration)) return;
      if (overlayResult != null) {
        _screenTimeTracker.completeBreak();
      } else {
        _screenTimeTracker.deferPendingBreak(
          retryDelay: const Duration(seconds: 2),
        );
      }
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'life game business project screen',
          context: ErrorDescription('while presenting an eye-rest overlay'),
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not present the eye-rest break.')),
        );
      }
      if (_screenTimeTracker.isBreakCurrent(breakGeneration)) {
        _screenTimeTracker.deferPendingBreak(
          retryDelay: const Duration(seconds: 2),
        );
      }
    } finally {
      _isEyeBreakOpen = false;
    }
  }

  @override
  void dispose() {
    _screenTimeScope.dispose();
    super.dispose();
  }

  Future<void> _openTransaction(
    BuildContext context,
    ProjectTxnTypeEnum type,
    int currentBalance,
  ) async {
    // Prevent two rapid taps from stacking transaction routes. Besides being
    // confusing, nested sheets could reactivate screen-time tracking while a
    // second transaction form is still visible.
    if (!mounted || _isTransactionSheetOpen) return;
    _isTransactionSheetOpen = true;

    // Transaction entry is not an eligible project-work interval for Eye Break.
    _screenTimeScope.setActive(false);
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: false, // The sheet content renders its own handle.
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSizes.scale(28)),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        builder: (_) => AppBottomSheetSafeArea(
          child: TransactionSheet(
            projectId: widget.projectId,
            type: type,
            currentBalanceCents: currentBalance,
          ),
        ),
      );
    } finally {
      // Clear the guard before reactivating the scope: reactivation may
      // synchronously dispatch a break that became pending while opening the
      // sheet.
      _isTransactionSheetOpen = false;
      // The sheet may outlive this route. Never reactivate a disposed owner or
      // a project that is no longer available after the modal closes.
      if (mounted && context.mounted) {
        final projectStillExists =
            context.read<BusinessController>().projectById(widget.projectId) !=
            null;
        _screenTimeScope.setActive(projectStillExists);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BusinessController>();
    final project = controller.projectById(widget.projectId);
    final palette = context.palette;
    final strings = AppStrings.instance;
    // Derive tile height from the effective body-label scale rather than
    // scale(1.0), which can under-report nonlinear accessibility scaling.
    final textScaler = MediaQuery.textScalerOf(context);
    final transactionTextScale = (textScaler.scale(16) / 16)
        .clamp(1.0, 2.5)
        .toDouble();
    final transactionAspectRatio = (2.5 / transactionTextScale)
        .clamp(1.35, 2.5)
        .toDouble();

    final metrics = controller.metricsFor(widget.projectId);
    if (controller.status == RequestStatusEnum.failure) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            project?.name ?? strings.tabBusiness,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(AppSizes.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  strings.async_errorTitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                AppSizes.gapH8,
                Text(
                  strings.async_errorBody,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: palette.muted,
                  ),
                ),
                AppSizes.gapH12,
                OutlinedButton(
                  onPressed: controller.refresh,
                  child: Text(strings.async_retry),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (project == null || metrics == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            project?.name ?? strings.tabBusiness,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: Center(child: Text(strings.businessProjectUnavailable)),
      );
    }
    final transactions = controller.transactionsFor(widget.projectId);
    final nextCustomers = metrics.nextLevelCustomers;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final panelBackground = isDark
        ? AppColors.focusPanelDarkBackground
        : AppColors.focusPanelLightBackground;
    final panelBorder = isDark
        ? AppColors.focusPanelDarkBorder
        : AppColors.focusPanelLightBorder;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: strings.back,
          icon: AppSvgIcon(
            AppAssets.iconChevronLeft,
            size: AppSizes.iconM,
          ),
        ),
        title: Text(
          project.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ColoredBox(
        color: palette.background,
        child: SafeArea(
          top: false,
          child: AppContentWidth(
            maxWidth: 480,
            child: ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSizes.s16,
                AppSizes.s12,
                AppSizes.s16,
                AppSizes.s32,
              ),
              children: [
                BusinessVisualCard(
                  eyebrow: 'PROJECT PERFORMANCE',
                  title: project.name,
                  subtitle: 'Track the decisions behind sustainable growth',
                  useArtworkBackground: false,
                ),
                AppSizes.gapH12,
                AppCard(
                  backgroundColor: panelBackground,
                  borderColor: panelBorder,
                  radius: AppSizes.scale(16),
                  padding: EdgeInsets.all(AppSizes.s16),
                  child: Column(
                    children: [
                      Text(
                        strings.businessBudget,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: palette.muted,
                        ),
                      ),
                      AppSizes.gapH4,
                      SizedBox(
                        width: double.infinity,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            BusinessFormatters.money(metrics.balanceCents),
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontSize: AppFontSizes.businessAmount,
                              color: isDark
                                  ? AppColors.businessMoneyDark
                                  : AppColors.businessMoneyLight,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      AppSizes.gapH4,
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '${BusinessFormatters.count(metrics.customerCount)} ${strings.businessCustomers} · ${strings.businessSales} ${BusinessFormatters.money(metrics.salesCents)}',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                AppSizes.gapH12,
                AppCard(
                  backgroundColor: panelBackground,
                  borderColor: panelBorder,
                  radius: AppSizes.scale(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                strings.businessLevelShort(metrics.levelNumber),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: palette.muted),
                              ),
                            ),
                            AppSizes.gapW8,
                            Expanded(
                              child: Text(
                                '${BusinessFormatters.count(metrics.customerCount)} / ${BusinessFormatters.count(nextCustomers)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppSizes.gapH8,
                      AppProgressBar(
                        value: metrics.progressToNextLevel,
                        height: AppSizes.scale(5),
                        trackColor: isDark
                            ? AppColors.businessProgressDarkTrack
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

                    ],
                  ),
                ),
                AppSizes.gapH12,
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: AppSizes.s8,
                    mainAxisSpacing: AppSizes.s8,
                    childAspectRatio: transactionAspectRatio,
                    children: [
                      _TransactionAction(
                        type: ProjectTxnTypeEnum.promote,
                        subtitle: strings.businessReducesBudget,
                        backgroundColor: panelBackground,
                        borderColor: panelBorder,
                        onTap: () => _openTransaction(
                          context,
                          ProjectTxnTypeEnum.promote,
                          metrics.balanceCents,
                        ),
                      ),
                      _TransactionAction(
                        type: ProjectTxnTypeEnum.sell,
                        subtitle: strings.businessIncreasesBudget,
                        backgroundColor: panelBackground,
                        borderColor: panelBorder,
                        onTap: () => _openTransaction(
                          context,
                          ProjectTxnTypeEnum.sell,
                          metrics.balanceCents,
                        ),
                      ),
                      _TransactionAction(
                        type: ProjectTxnTypeEnum.purchase,
                        subtitle: strings.businessReducesBudget,
                        backgroundColor: panelBackground,
                        borderColor: panelBorder,
                        onTap: () => _openTransaction(
                          context,
                          ProjectTxnTypeEnum.purchase,
                          metrics.balanceCents,
                        ),
                      ),
                      _TransactionAction(
                        type: ProjectTxnTypeEnum.newCustomer,
                        subtitle: strings.businessAddsCustomer,
                        backgroundColor: panelBackground,
                        borderColor: panelBorder,
                        onTap: () => _openTransaction(
                          context,
                          ProjectTxnTypeEnum.newCustomer,
                          metrics.balanceCents,
                        ),
                      ),
                    ],
                  ),
                ),
                AppSizes.gapH16,
                Text(
                  strings.businessRecentTransactions,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: palette.muted,
                  ),
                ),
                AppSizes.gapH8,
                if (transactions.isEmpty)
                  AppCard(
                    backgroundColor: panelBackground,
                    borderColor: panelBorder,
                    radius: AppSizes.scale(14),
                    padding: EdgeInsets.all(AppSizes.s12),
                    child: Text(
                      strings.businessNoTransactions,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  )
                else
                  ...transactions.take(12).map((transaction) {
                    final isIncome = transaction.type == ProjectTxnTypeEnum.sell;
                    final isCustomer = transaction.type == ProjectTxnTypeEnum.newCustomer;
                    final signedAmount = isCustomer
                        ? '+1 ${strings.businessCustomerSingular}'
                        : '${isIncome ? '+' : '−'}${BusinessFormatters.money(transaction.amountCents)}';
                    final color = isIncome || isCustomer
                        ? (isDark
                            ? AppColors.businessMoneyDark
                            : AppColors.businessMoneyLight)
                        : palette.danger;
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSizes.s8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              transaction.type.label,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerEnd,
                              child: Text(
                                signedAmount,
                                maxLines: 1,
                                textDirection: TextDirection.ltr,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      color: color,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TransactionAction extends StatelessWidget {
  const _TransactionAction({
    required this.type,
    required this.subtitle,
    required this.backgroundColor,
    required this.borderColor,
    required this.onTap,
  });

  final ProjectTxnTypeEnum type;
  final String subtitle;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      radius: AppSizes.scale(16),
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: AppSizes.s8,
        vertical: AppSizes.s8,
      ),
      onTap: onTap,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              type.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontSize: 15,
              ),
              textAlign: TextAlign.center,
            ),
            AppSizes.gapH4,
            Text(
              subtitle,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}