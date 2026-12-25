import 'package:flutter/foundation.dart' show immutable, ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/theme/app_colors.dart';

@immutable
class StroopColorOption {
  const StroopColorOption(this.label, this.color, this.textColor);

  final String label;
  final Color color;
  final Color textColor;
}

const List<StroopColorOption> defaultStroopColors = [
  StroopColorOption('RED', AppColors.colorFFE53935, Colors.white),
  StroopColorOption('GREEN', AppColors.colorFF3FA34D, Colors.white),
  StroopColorOption('PURPLE', AppColors.colorFF8E24AA, Colors.white),
  StroopColorOption('YELLOW', AppColors.colorFFF6C930, AppColors.colorFF201A0E),
  StroopColorOption('ORANGE', AppColors.colorFFFB8C00, Colors.white),
  StroopColorOption('BLUE', AppColors.colorFF1E88E5, Colors.white),
];

class StroopScoreHeader extends StatelessWidget {
  const StroopScoreHeader({
    super.key,
    required this.score,
    required this.streak,
    required this.primaryTextColor,
    required this.mutedTextColor,
    required this.backTooltip,
    required this.onBack,
  });

  final int score;
  final int streak;
  final Color primaryTextColor;
  final Color mutedTextColor;
  final String backTooltip;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        IconButton(
          tooltip: backTooltip,
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          onPressed: onBack,
          icon: Icon(Icons.arrow_back, color: primaryTextColor, size: 22),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'SCORE',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: mutedTextColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
            Text(
              '$score',
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: primaryTextColor,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                height: 1.1,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const Spacer(),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.local_fire_department_rounded,
              color: AppColors.colorFFF5A623,
              size: 22,
            ),
            const SizedBox(width: 4),
            Text(
              '$streak',
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.colorFFF5A623,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class StroopRoundTimer extends StatelessWidget {
  const StroopRoundTimer({
    super.key,
    required this.valueListenable,
    required this.trackColor,
    required this.colorForRemaining,
  });

  final ValueListenable<double> valueListenable;
  final Color trackColor;
  final Color Function(double remaining) colorForRemaining;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: valueListenable,
      builder: (context, remaining, _) {
        final barColor = colorForRemaining(remaining);
        return ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: SizedBox(
            height: 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: trackColor),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: remaining,
                    heightFactor: 1.0,
                    child: ColoredBox(color: barColor),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class StroopPrompt extends StatelessWidget {
  const StroopPrompt({
    super.key,
    required this.text,
    required this.animationKey,
    required this.textColor,
  });

  final String text;
  final String animationKey;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 140),
      child: Text(
        text,
        key: ValueKey<String>(animationKey),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: textColor.withValues(alpha: 0.85),
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class StroopWordDisplay extends StatelessWidget {
  const StroopWordDisplay({
    super.key,
    required this.word,
    required this.animationKey,
    required this.inkColor,
    required this.isLightTheme,
  });

  final String word;
  final String animationKey;
  final Color inkColor;
  final bool isLightTheme;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 140),
      child: FittedBox(
        key: ValueKey<String>(animationKey),
        fit: BoxFit.scaleDown,
        child: Text(
          word,
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: inkColor,
            fontSize: 60,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.8,
            height: 1.05,
            shadows: [
              Shadow(
                color: inkColor.withValues(alpha: isLightTheme ? 0.35 : 0.65),
                blurRadius: isLightTheme ? 16 : 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StroopAnswerGrid extends StatelessWidget {
  const StroopAnswerGrid({
    super.key,
    required this.colors,
    required this.buttonOrder,
    required this.buttonBackgroundOrder,
    required this.isLightTheme,
    required this.enabled,
    required this.onColorSelected,
    this.crossAxisCount = 3,
  });

  final List<StroopColorOption> colors;
  final List<int> buttonOrder;
  final List<int> buttonBackgroundOrder;
  final bool isLightTheme;
  final bool enabled;
  final ValueChanged<int> onColorSelected;
  final int crossAxisCount;

  @override
  Widget build(BuildContext context) {
    assert(buttonOrder.length == colors.length);
    assert(buttonBackgroundOrder.length == colors.length);
    assert(buttonOrder.every((index) => index >= 0 && index < colors.length));
    assert(
      buttonBackgroundOrder.every(
        (index) => index >= 0 && index < colors.length,
      ),
    );

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: crossAxisCount > 3 ? 6 : 10,
        mainAxisSpacing: crossAxisCount > 3 ? 6 : 10,
        childAspectRatio: 1.65,
      ),
      itemCount: colors.length,
      itemBuilder: (context, index) {
        final labelIndex = buttonOrder[index];
        final backgroundIndex = buttonBackgroundOrder[index];
        final labelItem = colors[labelIndex];
        final backgroundItem = colors[backgroundIndex];

        return _StroopColorButton(
          label: labelItem.label,
          color: backgroundItem.color,
          textColor: backgroundItem.textColor,
          isLightTheme: isLightTheme,
          enabled: enabled,
          onTap: () => onColorSelected(labelIndex),
        );
      },
    );
  }
}

class _StroopColorButton extends StatelessWidget {
  const _StroopColorButton({
    required this.label,
    required this.color,
    required this.textColor,
    required this.isLightTheme,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final Color color;
  final Color textColor;
  final bool isLightTheme;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: isLightTheme ? 0.30 : 0.45),
            blurRadius: isLightTheme ? 10 : 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: color,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: enabled ? onTap : null,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  label,
                  textDirection: TextDirection.ltr,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class StroopProgressLabel extends StatelessWidget {
  const StroopProgressLabel({
    super.key,
    required this.text,
    required this.textColor,
  });

  final String text;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: textColor,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
