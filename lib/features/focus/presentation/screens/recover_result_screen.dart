import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/domain/attention_rules.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_focus_action_buttons.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/widgets/focus_panel.dart';
import 'package:life_game/features/focus/presentation/widgets/recover_result_widgets.dart';

class RecoverResultScreen extends StatelessWidget {
  const RecoverResultScreen({
    required this.score,
    required this.beforeAttention,
    required this.afterAttention,
    required this.appliedDelta,
    this.progressNote,
    this.primaryMetricLabel,
    this.primaryMetricValue,
    this.secondaryMetricLabel,
    this.secondaryMetricValue,
    super.key,
  });

  final int score;
  final double beforeAttention;
  final double afterAttention;
  final double appliedDelta;
  final String? progressNote;
  final String? primaryMetricLabel;
  final String? primaryMetricValue;
  final String? secondaryMetricLabel;
  final String? secondaryMetricValue;

  static Future<void> open(
    BuildContext context, {
    required String gameName,
    required int score,
    required AttentionApplyResult result,
    String? progressNote,
    String? primaryMetricLabel,
    String? primaryMetricValue,
    String? secondaryMetricLabel,
    String? secondaryMetricValue,
  }) => _openInternal(
    context,
    gameName: gameName,
    score: score,
    beforeAttention: result.before,
    afterAttention: result.after,
    appliedDelta: result.appliedDelta,
    progressNote: progressNote,
    primaryMetricLabel: primaryMetricLabel,
    primaryMetricValue: primaryMetricValue,
    secondaryMetricLabel: secondaryMetricLabel,
    secondaryMetricValue: secondaryMetricValue,
  );

  static Future<void> openOutcome(
    BuildContext context, {
    required String gameName,
    required FocusRecoveryOutcome outcome,
    String? primaryMetricLabel,
    String? primaryMetricValue,
    String? secondaryMetricLabel,
    String? secondaryMetricValue,
  }) {
    final accLabel = _formatMmSs(outcome.accumulatedSeconds);
    final thresholdLabel = _formatMmSs(outcome.thresholdSeconds);
    final progressNote = outcome.earnedReward
        ? 'Goal reached! Timer progress: $accLabel / $thresholdLabel toward next +10%.'
        : 'Logged +${_formatMmSs(outcome.addedSeconds)}. Progress: $accLabel / $thresholdLabel for +10% focus.';

    return _openInternal(
      context,
      gameName: gameName,
      score: outcome.score,
      beforeAttention: outcome.attentionBefore,
      afterAttention: outcome.attentionAfter,
      appliedDelta: outcome.result?.appliedDelta ?? 0,
      progressNote: progressNote,
      primaryMetricLabel: primaryMetricLabel,
      primaryMetricValue: primaryMetricValue,
      secondaryMetricLabel: secondaryMetricLabel,
      secondaryMetricValue: secondaryMetricValue,
    );
  }

  static String _formatMmSs(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final minutes = (safe ~/ 60).toString().padLeft(2, '0');
    final seconds = (safe % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  static Future<void> _openInternal(
    BuildContext context, {
    required String gameName,
    required int score,
    required double beforeAttention,
    required double afterAttention,
    required double appliedDelta,
    String? progressNote,
    String? primaryMetricLabel,
    String? primaryMetricValue,
    String? secondaryMetricLabel,
    String? secondaryMetricValue,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/recover-result'),
      builder: (pageContext) {
        final isLightTheme =
            Theme.of(pageContext).brightness == Brightness.light;
        final compactWidth = MediaQuery.sizeOf(pageContext).width <= 420;

        return Scaffold(
          backgroundColor: Theme.of(pageContext).colorScheme.surface,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            toolbarHeight: AppSizes.appBarHeight,
            titleSpacing: AppSizes.s16,
            title: Text(
              recoverResultTitleForGame(gameName),
              style: AppTextTheme.brand(
                size: compactWidth ? 19 : 21,
                color: isLightTheme
                    ? AppColors.focusSchulteHeaderLightForeground
                    : AppColors.focusSchulteHeaderDarkForeground,
                letterSpacing: 0.05,
              ),
            ),
            bottom: PreferredSize(
              preferredSize: Size.fromHeight(AppSizes.borderWidth),
              child: Divider(
                height: AppSizes.borderWidth,
                thickness: AppSizes.borderWidth,
                color: isLightTheme
                    ? AppColors.focusSchulteHeaderLightBorder
                    : AppColors.focusSchulteHeaderDarkBorder,
              ),
            ),
          ),
          body: RecoverResultScreen(
            score: score,
            beforeAttention: beforeAttention,
            afterAttention: afterAttention,
            appliedDelta: appliedDelta,
            progressNote: progressNote,
            primaryMetricLabel: primaryMetricLabel,
            primaryMetricValue: primaryMetricValue,
            secondaryMetricLabel: secondaryMetricLabel,
            secondaryMetricValue: secondaryMetricValue,
          ),
        );
      },
    ),
  );

  AttentionZoneEnum get _afterZone => AttentionRules.zoneFor(afterAttention);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isTimedResult = primaryMetricValue != null;
    final gained = appliedDelta;
    final gainedLabel = gained == gained.roundToDouble()
        ? gained.toStringAsFixed(0)
        : gained.toStringAsFixed(1);
    final zoneColor = p.zoneColor(_afterZone);

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSizes.s16,
          2,
          AppSizes.s16,
          AppSizes.s16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isTimedResult) ...[
                      RecoverResultTimeSummary(
                        value: primaryMetricValue!,
                        label: primaryMetricLabel ?? 'TIME',
                        secondaryLabel: secondaryMetricLabel,
                        secondaryValue: secondaryMetricValue,
                      ),
                      AppSizes.gapH16,
                    ],
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: RecoverResultMetricCard(
                              label: isTimedResult
                                  ? 'Performance'
                                  : 'Performance score',
                              value: '$score',
                              valueColor: p.gold,
                              suffix: isTimedResult ? null : '/ 100',
                            ),
                          ),
                          AppSizes.gapW8,
                          Expanded(
                            child: RecoverResultMetricCard(
                              label: 'Recovery points',
                              value: '+$gainedLabel%',
                              valueColor: zoneColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (progressNote != null) ...[
                      AppSizes.gapH12,
                      FocusPanel(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSizes.s16,
                          vertical: AppSizes.s12,
                        ),
                        child: Text(
                          progressNote!,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: p.onSurface,
                                fontWeight: FontWeight.w500,
                                height: 1.35,
                              ),
                        ),
                      ),
                    ],
                    AppSizes.gapH12,
                    RecoverResultAttentionCard(
                      beforeAttention: beforeAttention,
                      afterAttention: afterAttention,
                      zoneLabel: recoverResultZoneLabel(_afterZone),
                      zoneColor: zoneColor,
                    ),
                    AppSizes.gapH12,
                    const RecoverResultDisclaimer(),
                    AppSizes.gapH12,
                  ],
                ),
              ),
            ),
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
