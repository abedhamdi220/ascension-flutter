import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/features/focus/presentation/screens/focus_sheets.dart';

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

  String get _resultTitle => switch (gameName.toLowerCase()) {
    'schulte table' => 'Schulte result',
    'stroop effect' => 'Stroop result',
    _ => '$gameName result',
  };

  String get _afterZoneLabel => switch (result.afterZone) {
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
    final gained = result.appliedDelta;
    final gainedLabel = gained == gained.roundToDouble()
        ? gained.toStringAsFixed(0)
        : gained.toStringAsFixed(1);
    final before = result.before.floor();
    final after = result.after.floor();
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
            FocusSheetTitle(title: _resultTitle),
            AppSizes.gapH16,
            if (isTimedResult) ...[
              _buildTimeSummary(context),
              AppSizes.gapH16,
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _buildMetricCard(
                    context,
                    label: isTimedResult ? 'Performance' : 'Performance score',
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
                    value: '+$gainedLabel',
                    valueColor: zoneColor,
                    suffix: null,
                  ),
                ),
              ],
            ),
            AppSizes.gapH12,
            FocusPanel(
              padding: EdgeInsets.all(AppSizes.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FocusZoneBar(value: result.after),
                  AppSizes.gapH4,
                  Text(
                    '$before ← $after · $_afterZoneLabel',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
              'An interactive indicator for personal performance tracking, '
              'not a medical measure of focus.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: p.muted,
                height: 1.4,
              ),
            ),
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
