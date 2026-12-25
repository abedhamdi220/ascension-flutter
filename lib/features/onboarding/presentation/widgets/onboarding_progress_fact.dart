import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';

class OnboardingProgressFact extends StatelessWidget {
  const OnboardingProgressFact({
    required this.value,
    this.suffix,
    required this.description,
    super.key,
  });

  final String value;
  final String? suffix;
  final String description;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.s16,
        vertical: AppSizes.s16,
      ),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.outline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.20),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: AppSizes.scale(64),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.clip,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: p.gold,
                      fontSize: AppSizes.font(20, min: 18, max: 22),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (suffix != null)
                  Text(
                    suffix!,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: p.muted,
                      fontSize: AppSizes.font(10, min: 9, max: 10),
                    ),
                  ),
              ],
            ),
          ),
          AppSizes.gapW10,
          Expanded(
            child: Text(
              description,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: p.onSurface,
                fontSize: AppSizes.font(13, min: 13, max: 13),
                height: 1.38,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
