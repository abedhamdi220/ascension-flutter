import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/features/skills/presentation/theme/skills_palette.dart';

class SkillSessionMetricCard extends StatelessWidget {
  const SkillSessionMetricCard({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppSizes.s10),
      decoration: BoxDecoration(
        color: SkillsPalette.skillSessionCardBackground,
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        border: Border.all(color: SkillsPalette.skillSessionCardBorder),
        boxShadow: const [
          BoxShadow(
            color: SkillsPalette.skillSessionScrim,
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontFamily: AppFontFamilies.body,
              fontSize: AppSizes.font(10, min: 10, max: 10),
              color: SkillsPalette.skillSessionMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          AppSizes.gapH4,
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontFamily: AppFontFamilies.body,
                fontSize: AppSizes.font(22, min: 22, max: 22),
                color: SkillsPalette.skillSessionMetricValue,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SkillSessionEndButton extends StatelessWidget {
  const SkillSessionEndButton({
    super.key,
    required this.label,
    required this.enabled,
    required this.onTap,
    required this.textStyle,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.radiusButton);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: enabled
                  ? const [
                      SkillsPalette.skillSessionEndStart,
                      SkillsPalette.skillSessionEndEnd,
                    ]
                  : [
                      SkillsPalette.skillSessionEndStart.withValues(
                        alpha: 0.45,
                      ),
                      SkillsPalette.skillSessionEndEnd.withValues(alpha: 0.45),
                    ],
            ),
            border: Border.all(
              color: SkillsPalette.skillSessionEndBorder.withValues(
                alpha: enabled ? 1 : 0.45,
              ),
            ),
            borderRadius: radius,
            boxShadow: enabled
                ? const [
                    BoxShadow(
                      color: SkillsPalette.skillSessionScrim,
                      blurRadius: 14,
                      offset: Offset(0, 5),
                    ),
                  ]
                : const [],
          ),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: AppSizes.buttonHeight),
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSizes.s12),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle.copyWith(
                      color: AppColors.skillSessionEndText.withValues(
                        alpha: enabled ? 1 : 0.55,
                      ),
                    ),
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
