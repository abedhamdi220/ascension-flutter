import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';

class DailyPerformance extends StatelessWidget {
  const DailyPerformance({
    required this.xp,
    required this.tierName,
    required this.remaining,
    required this.nextTierName,
    this.blockerHint,
    super.key,
  });

  final int xp;
  final String tierName;
  final int? remaining;
  final String? nextTierName;
  final String? blockerHint;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final p = context.palette;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final remainingXp = remaining;
    final targetTierName = nextTierName;
    final hint = blockerHint;
    final remainingLabel = remainingXp == null || targetTierName == null
        ? strings.homeTopRankReached
        : (hint ?? strings.homeRemainingToTier(remainingXp, targetTierName));

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 320;
        return Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: AppSizes.s12,
            vertical: AppSizes.s10,
          ),
          decoration: BoxDecoration(
            // Editorial daily-performance strip from the V11.4 reference design.
            color: isLight
                ? AppColors.colorFFF6F0E6
                : AppColors.foundationAddDarkBackground,
            borderRadius: BorderRadius.circular(AppSizes.scale(12)),
            border: BorderDirectional(
              start: BorderSide(
                color: isLight
                    ? AppColors.colorFFB08B52
                    : AppColors.colorFFA98B59,
                width: AppSizes.scale(2),
              ),
            ),
          ),
          child: isNarrow
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _DailyPerformanceDetails(
                      xp: xp,
                      tierName: tierName,
                      muted: p.muted,
                      foreground: p.onSurface,
                    ),
                    SizedBox(height: AppSizes.s6),
                    Text(
                      remainingLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: p.muted,
                        fontSize: AppSizes.font(9, min: 9, max: 10),
                        height: 1.25,
                      ),
                    ),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: _DailyPerformanceDetails(
                        xp: xp,
                        tierName: tierName,
                        muted: p.muted,
                        foreground: p.onSurface,
                      ),
                    ),
                    SizedBox(width: AppSizes.s8),
                    Flexible(
                      child: Text(
                        remainingLabel,
                        textAlign: TextAlign.end,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: p.muted,
                          fontSize: AppSizes.font(9, min: 9, max: 10),
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _DailyPerformanceDetails extends StatelessWidget {
  const _DailyPerformanceDetails({
    required this.xp,
    required this.tierName,
    required this.muted,
    required this.foreground,
  });

  final int xp;
  final String tierName;
  final Color muted;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          strings.homeDailyPerformance.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: muted,
            fontSize: AppSizes.font(9, min: 9, max: 10),
            letterSpacing: 1.0,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),
        SizedBox(height: AppSizes.s4),
        Text(
          strings.homeDailyXp(xp, tierName),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: foreground,
            fontSize: AppSizes.font(12, min: 11, max: 13),
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
        ),
      ],
    );
  }
}
