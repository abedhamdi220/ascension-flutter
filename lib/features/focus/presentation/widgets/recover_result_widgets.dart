import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/widgets/focus_panel.dart';
import 'package:life_game/features/focus/presentation/widgets/focus_zone_bar.dart';

String recoverResultTitleForGame(String gameName) => switch (
  gameName.toLowerCase()
) {
  'schulte table' => 'Schulte result',
  'stroop effect' => 'Stroop result',
  _ => '$gameName result',
};

String recoverResultZoneLabel(AttentionZoneEnum zone) => switch (zone) {
  AttentionZoneEnum.deepFocus => 'Deep Focus',
  AttentionZoneEnum.sustained => 'Sustained Focus',
  AttentionZoneEnum.fragmented => 'Fragmented',
  AttentionZoneEnum.popcorn => 'Popcorn',
  AttentionZoneEnum.critical => 'Critical',
};

class RecoverResultTimeSummary extends StatelessWidget {
  const RecoverResultTimeSummary({
    required this.value,
    this.label = 'TIME',
    this.secondaryLabel,
    this.secondaryValue,
    super.key,
  });

  final String value;
  final String label;
  final String? secondaryLabel;
  final String? secondaryValue;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Column(
      children: [
        Text(
          label.toUpperCase(),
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
            value,
            textDirection: TextDirection.ltr,
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: p.onSurface,
              fontSize: AppSizes.font(48, min: 40, max: 48),
              fontWeight: FontWeight.w700,
              height: 1.05,
            ),
          ),
        ),
        if (secondaryValue != null) ...[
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
                '${secondaryLabel ?? 'Best'} · $secondaryValue',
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
}

class RecoverResultMetricCard extends StatelessWidget {
  const RecoverResultMetricCard({
    required this.label,
    required this.value,
    required this.valueColor,
    this.suffix,
    super.key,
  });

  final String label;
  final String value;
  final Color valueColor;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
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
                    suffix!,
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

class RecoverResultAttentionCard extends StatelessWidget {
  const RecoverResultAttentionCard({
    required this.beforeAttention,
    required this.afterAttention,
    required this.zoneLabel,
    required this.zoneColor,
    super.key,
  });

  final double beforeAttention;
  final double afterAttention;
  final String zoneLabel;
  final Color zoneColor;

  @override
  Widget build(BuildContext context) => FocusPanel(
    padding: EdgeInsets.all(AppSizes.s16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FocusZoneBar(value: afterAttention),
        AppSizes.gapH4,
        Text(
          '${beforeAttention.floor()} ← ${afterAttention.floor()} · $zoneLabel',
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
  );
}

class RecoverResultDisclaimer extends StatelessWidget {
  const RecoverResultDisclaimer({super.key});

  @override
  Widget build(BuildContext context) => Text(
    'An interactive indicator for personal performance tracking, '
    'not a medical measure of focus.',
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      color: context.palette.muted,
      height: 1.4,
    ),
  );
}
