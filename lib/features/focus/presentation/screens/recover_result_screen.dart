import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/domain/attention_rules.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/screens/focus_sheets.dart';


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
              switch (gameName.toLowerCase()) {
                'schulte table' => 'Schulte result',
                'stroop effect' => 'Stroop result',
                _ => '$gameName result',
              },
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

  String get _afterZoneLabel => switch (_afterZone) {
    AttentionZoneEnum.deepFocus => 'Deep Focus',
    AttentionZoneEnum.sustained => 'Sustained Focus',
    AttentionZoneEnum.fragmented => 'Fragmented',
    AttentionZoneEnum.popcorn => 'Popcorn',
    AttentionZoneEnum.critical => 'Critical',
  };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isTimedResult = primaryMetricValue != null;
    final gained = appliedDelta;
    final gainedLabel = gained == gained.roundToDouble()
        ? gained.toStringAsFixed(0)
        : gained.toStringAsFixed(1);
    final before = beforeAttention.floor();
    final after = afterAttention.floor();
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
                      _buildTimeSummary(context),
                      AppSizes.gapH16,
                    ],
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _buildMetricCard(
                              context,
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
                            child: _buildMetricCard(
                              context,
                              label: 'Recovery points',
                              value: '+$gainedLabel%',
                              valueColor: zoneColor,
                              suffix: null,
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
                    FocusPanel(
                      padding: EdgeInsets.all(AppSizes.s16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FocusZoneBar(value: afterAttention),
                          AppSizes.gapH4,
                          Text(
                            '$before ← $after · $_afterZoneLabel',
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                              color: zoneColor,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppSizes.gapH12,
                    Text(
                      'An interactive indicator for personal performance '
                          'tracking, not a medical measure of focus.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: p.muted,
                        height: 1.4,
                      ),
                    ),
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

  Widget _buildTimeSummary(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        Text(
          (primaryMetricLabel ?? 'TIME').toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: p.muted,
            letterSpacing: 1,
            fontWeight: FontWeight.w700,
          ),
        ),
        AppSizes.gapH4,
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            primaryMetricValue!,
            textDirection: TextDirection.ltr,
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: p.onSurface,
              fontSize: AppSizes.font(48, min: 40, max: 48),
              fontWeight: FontWeight.w700,
              height: 1.05,
            ),
          ),
        ),
        if (secondaryMetricValue != null) ...[
          AppSizes.gapH8,
          DecoratedBox(
            decoration: BoxDecoration(
              color: p.gold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              border: Border.all(
                color: p.gold.withValues(alpha: 0.38),
                width: AppSizes.borderWidth,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSizes.s12,
                vertical: AppSizes.s6,
              ),
              child: Text(
                '${secondaryMetricLabel ?? 'Best'} · $secondaryMetricValue',
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: p.gold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMetricCard(
    BuildContext context, {
    required String label,
    required String value,
    required Color valueColor,
    required String? suffix,
  }) {
    final p = context.palette;
    return FocusPanel(
      padding: EdgeInsets.all(AppSizes.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: p.muted,
              height: 1.2,
            ),
          ),
          AppSizes.gapH4,
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  textDirection: TextDirection.ltr,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: valueColor,
                    fontSize: AppSizes.font(24, min: 22, max: 24),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (suffix != null) ...[
                  AppSizes.gapW4,
                  Text(
                    suffix,
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: p.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}