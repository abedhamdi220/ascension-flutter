import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';

class StreakBadge extends StatelessWidget {
  const StreakBadge({required this.days, super.key});

  static final intl.NumberFormat _numberFormat =
      intl.NumberFormat.decimalPattern('en');

  final int days;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final strings = AppStrings.instance;
    return Semantics(
      label: strings.homeStreakSemantics(days),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppSizes.s10,
          vertical: AppSizes.s6,
        ),
        decoration: BoxDecoration(
          color: Color.lerp(p.surface, p.gold, 0.10)!,
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          border: Border.all(color: Color.lerp(p.outline, p.gold, 0.45)!),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppSvgIcon(AppAssets.iconFlame, size: AppSizes.iconS),
            AppSizes.gapW4,
            Text(
              '${_numberFormat.format(days)} ${strings.homeStreakUnit}',
              maxLines: 1,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: p.gold,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomeGreeting extends StatelessWidget {
  const HomeGreeting({required this.name, super.key});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final p = context.palette;

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final isCompact = constraints.maxWidth < 340 || textScale > 1.15;
        final greetingText = Text(
          strings.homeGreeting(name),
          softWrap: true,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: p.onSurface,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
        );
        final taglineText = Text(
          strings.homeJourneyTagline,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: p.gold,
            fontSize: AppSizes.font(9, min: 9, max: 10),
            fontWeight: FontWeight.w700,
            letterSpacing: 1.15,
          ),
        );
        final continuesText = Text(
          strings.homeJourneyContinues,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: isCompact ? TextAlign.start : TextAlign.end,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: p.muted,
            fontSize: AppSizes.font(9, min: 9, max: 10),
          ),
        );

        if (isCompact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              taglineText,
              SizedBox(height: AppSizes.s4),
              greetingText,
              SizedBox(height: AppSizes.s4),
              continuesText,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  taglineText,
                  SizedBox(height: AppSizes.s4),
                  greetingText,
                ],
              ),
            ),
            AppSizes.gapW8,
            Expanded(
              flex: 1,
              child: Padding(
                padding: EdgeInsets.only(bottom: AppSizes.s4),
                child: continuesText,
              ),
            ),
          ],
        );
      },
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.titleMedium?.copyWith(
      fontSize: AppSizes.font(13, min: 12, max: 13),
      fontWeight: FontWeight.w700,
    ),
  );
}
