import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/features/focus/presentation/screens/focus_sheets.dart';
import 'package:life_game/features/focus/presentation/widgets/recover_result_widgets.dart';

class RecoverResultSheet extends StatelessWidget {
  const RecoverResultSheet({
    required this.gameName,
    required this.score,
    required this.result,
    this.primaryMetricLabel,
    this.primaryMetricValue,
    this.secondaryMetricLabel,
    this.secondaryMetricValue,
    super.key,
  });

  final String gameName;
  final int score;
  final AttentionApplyResult result;
  final String? primaryMetricLabel;
  final String? primaryMetricValue;
  final String? secondaryMetricLabel;
  final String? secondaryMetricValue;

  static Future<void> show(
    BuildContext context, {
    required String gameName,
    required int score,
    required AttentionApplyResult result,
    String? primaryMetricLabel,
    String? primaryMetricValue,
    String? secondaryMetricLabel,
    String? secondaryMetricValue,
  }) => showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    useRootNavigator: false,
    showDragHandle: false,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => AppBottomSheetSafeArea(
      child: RecoverResultSheet(
        gameName: gameName,
        score: score,
        result: result,
        primaryMetricLabel: primaryMetricLabel,
        primaryMetricValue: primaryMetricValue,
        secondaryMetricLabel: secondaryMetricLabel,
        secondaryMetricValue: secondaryMetricValue,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isTimedResult = primaryMetricValue != null;
    final gained = result.appliedDelta;
    final gainedLabel = gained == gained.roundToDouble()
        ? gained.toStringAsFixed(0)
        : gained.toStringAsFixed(1);
    final zoneColor = p.zoneColor(result.afterZone);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSizes.s16,
        AppSizes.s10,
        AppSizes.s16,
        AppSizes.s16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FocusSheetHandle(),
            AppSizes.gapH12,
            FocusSheetTitle(title: recoverResultTitleForGame(gameName)),
            AppSizes.gapH16,
            if (isTimedResult) ...[
              RecoverResultTimeSummary(
                value: primaryMetricValue!,
                label: primaryMetricLabel ?? 'TIME',
                secondaryLabel: secondaryMetricLabel,
                secondaryValue: secondaryMetricValue,
              ),
              AppSizes.gapH16,
            ],
            Row(
              // The sheet body is inside a vertical scroll view, so its
              // maximum height is intentionally unbounded. Stretching the
              // row's children would pass an infinite height constraint to
              // the metric cards. Let their content determine their height.
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: RecoverResultMetricCard(
                    label: isTimedResult ? 'Performance' : 'Performance score',
                    value: '$score',
                    valueColor: p.gold,
                    suffix: isTimedResult ? null : '/ 100',
                  ),
                ),
                AppSizes.gapW8,
                Expanded(
                  child: RecoverResultMetricCard(
                    label: 'Recovery points',
                    value: '+$gainedLabel',
                    valueColor: zoneColor,
                  ),
                ),
              ],
            ),
            AppSizes.gapH12,
            RecoverResultAttentionCard(
              beforeAttention: result.before,
              afterAttention: result.after,
              zoneLabel: recoverResultZoneLabel(result.afterZone),
              zoneColor: zoneColor,
            ),
            AppSizes.gapH12,
            const RecoverResultDisclaimer(),
            AppSizes.gapH16,
            AppFocusPrimaryButton(
              label: 'Continue',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
