import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/widgets/focus_panel.dart';

class ActiveChessBanner extends StatelessWidget {
  const ActiveChessBanner({
    required this.displayLabel,
    required this.elapsedSeconds,
    required this.onFinish,
    required this.onDiscard,
    super.key,
  });

  final String displayLabel;
  final int elapsedSeconds;
  final VoidCallback onFinish;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final minutes = (elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (elapsedSeconds % 60).toString().padLeft(2, '0');

    return FocusPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.timer_outlined, color: p.gold, size: AppSizes.iconM),
              AppSizes.gapW8,
              Expanded(
                child: Text(
                  '$displayLabel · $minutes:$seconds',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: p.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          AppSizes.gapH12,
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onDiscard,
                  child: const Text('Discard'),
                ),
              ),
              AppSizes.gapW8,
              Expanded(
                child: ElevatedButton(
                  onPressed: onFinish,
                  child: const Text('Finish & Log'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class RecoverProgressRow extends StatelessWidget {
  const RecoverProgressRow({
    required this.label,
    required this.currentSeconds,
    required this.thresholdSeconds,
    super.key,
  });

  final String label;
  final int currentSeconds;
  final int thresholdSeconds;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ratio = thresholdSeconds > 0
        ? (currentSeconds / thresholdSeconds).clamp(0.0, 1.0)
        : 0.0;
    final curM = (currentSeconds ~/ 60).toString().padLeft(2, '0');
    final curS = (currentSeconds % 60).toString().padLeft(2, '0');
    final totM = (thresholdSeconds ~/ 60).toString().padLeft(2, '0');
    final totS = (thresholdSeconds % 60).toString().padLeft(2, '0');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1);
            final compact = constraints.maxWidth < 340 || textScale >= 1.5;
            final labelText = Text(
              label,
              maxLines: compact ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: p.muted, fontWeight: FontWeight.w600),
            );
            final timeText = Text(
              '$curM:$curS / $totM:$totS',
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: p.gold, fontWeight: FontWeight.w700),
            );

            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  labelText,
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: timeText,
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: labelText),
                AppSizes.gapW8,
                timeText,
              ],
            );
          },
        ),
        AppSizes.gapH4,
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: p.muted.withValues(alpha: 0.18),
            valueColor: AlwaysStoppedAnimation<Color>(p.gold),
          ),
        ),
      ],
    );
  }
}

class RecoverOptionTile extends StatelessWidget {
  const RecoverOptionTile({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.icon,
    this.trailingIcon = Icons.chevron_right,
    super.key,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final IconData? icon;
  final IconData trailingIcon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return FocusPanel(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.s16,
        vertical: AppSizes.s16,
      ),
      onTap: onTap,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: p.gold, size: AppSizes.iconM),
            AppSizes.gapW12,
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                  ),
                ),
                AppSizes.gapH4,
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: p.muted, fontSize: 13, height: 1.35),
                ),
              ],
            ),
          ),
          AppSizes.gapW8,
          Icon(trailingIcon, color: p.muted, size: AppSizes.iconM),
        ],
      ),
    );
  }
}
