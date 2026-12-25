import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/widgets/app_progress_bar.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/foundation/presentation/controllers/foundation_controller.dart';
import 'package:life_game/features/foundation/presentation/theme/foundation_palette.dart';

class FoundationSkillCard extends StatefulWidget {
  const FoundationSkillCard({
    super.key,
    required this.skill,
    required this.name,
    required this.onAddPoint,
    this.onLongPress,
  });

  final SkillModel skill;
  final String name;
  final VoidCallback onAddPoint;
  final ValueChanged<Offset>? onLongPress;

  @override
  State<FoundationSkillCard> createState() => _FoundationSkillCardState();
}

class _FoundationSkillCardState extends State<FoundationSkillCard> {
  Offset? _lastPointerDownPosition;

  String get _iconAsset {
    final key = (widget.skill.systemKey ?? widget.name).toLowerCase();
    if (key.contains('muscle')) return AppAssets.foundationDumbbell;
    if (key.contains('tendon')) return AppAssets.foundationTendons;
    if (key.contains('heart')) return AppAssets.foundationHeart;
    if (key.contains('cardio')) return AppAssets.foundationCardio;
    if (key.contains('flex')) return AppAssets.foundationFlexibility;
    return AppAssets.iconStar;
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<FoundationController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final xp = controller.skillXp(widget.skill.id);
    final level = SkillCurve.levelFor(xp);
    final progress = SkillCurve.progressFor(xp);
    final safeProgress = progress.isFinite
        ? progress.clamp(0.0, 1.0).toDouble()
        : 0.0;
    final currentXp = SkillCurve.currentLevelXp(xp);
    final requiredXp = SkillCurve.xpRequiredForNextLevel(xp);
    final radius = BorderRadius.circular(AppSizes.scale(13));
    final cardBackground = isDark
        ? FoundationPalette.foundationSkillDarkBackground
        : FoundationPalette.foundationSkillLightBackground;
    final cardBorder = isDark
        ? FoundationPalette.foundationSkillDarkBorder
        : FoundationPalette.foundationSkillLightBorder;
    final titleColor = isDark
        ? FoundationPalette.foundationSkillDarkTitle
        : FoundationPalette.foundationSkillLightTitle;
    final metaColor = isDark
        ? FoundationPalette.foundationSkillDarkMeta
        : FoundationPalette.foundationSkillLightMeta;
    final pointsColor = isDark
        ? FoundationPalette.foundationSkillDarkPoints
        : FoundationPalette.foundationSkillLightPoints;
    final iconBackground = isDark
        ? FoundationPalette.foundationSkillDarkIconBackground
        : FoundationPalette.foundationSkillLightIconBackground;
    final iconBorder = isDark
        ? FoundationPalette.foundationSkillDarkIconBorder
        : FoundationPalette.foundationSkillLightIconBorder;
    final iconColor = isDark
        ? AppColors.foundationSkillDarkIcon
        : FoundationPalette.foundationSkillLightIcon;
    final barTrack = isDark
        ? FoundationPalette.foundationSkillDarkTrack
        : FoundationPalette.foundationSkillLightTrack;
    final barStart = isDark
        ? FoundationPalette.foundationSkillDarkProgressStart
        : AppColors.foundationSkillLightProgressStart;
    final barEnd = isDark
        ? FoundationPalette.foundationSkillDarkProgressEnd
        : AppColors.foundationSkillLightProgressEnd;

    return Container(
      constraints: BoxConstraints(minHeight: AppSizes.scale(58)),
      decoration: BoxDecoration(
        color: cardBackground,
        borderRadius: radius,
        border: Border.all(color: cardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Listener(
          onPointerDown: widget.onLongPress == null
              ? null
              : (event) => _lastPointerDownPosition = event.position,
          child: InkWell(
            onLongPress: widget.onLongPress == null
                ? null
                : () {
              final callback = widget.onLongPress;
              if (callback == null) return;
              final fallback = context.findRenderObject() as RenderBox?;
              final anchor =
                  _lastPointerDownPosition ??
                      (fallback == null
                          ? Offset.zero
                          : fallback.localToGlobal(
                        fallback.size.center(Offset.zero),
                      ));
              callback(anchor);
            },
            borderRadius: radius,
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSizes.scale(10),
                AppSizes.scale(9),
                AppSizes.scale(10),
                AppSizes.scale(9),
              ),
              child: Row(
                children: [
                  Container(
                    width: AppSizes.scale(34),
                    height: AppSizes.scale(34),
                    decoration: BoxDecoration(
                      color: iconBackground,
                      borderRadius: BorderRadius.circular(AppSizes.scale(11)),
                      border: Border.all(color: iconBorder),
                    ),
                    alignment: Alignment.center,
                    child: AppSvgIcon(
                      _iconAsset,
                      size: AppSizes.scale(17),
                      color: iconColor,
                    ),
                  ),
                  SizedBox(width: AppSizes.scale(10)),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
                                  color: titleColor,
                                  fontSize: AppSizes.font(11, min: 10, max: 12),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            AppSizes.gapW8,
                            Text(
                              'Lv $level',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textDirection: TextDirection.ltr,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                color: isDark
                                    ? AppColors.foundationIntroMetaDark
                                    : AppColors.foundationIntroMetaLight,
                                fontSize: AppSizes.font(10, min: 10, max: 10),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: AppSizes.scale(6)),
                        AppProgressBar(
                          value: safeProgress,
                          height: AppSizes.scale(4),
                          trackColor: barTrack,
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [barStart, barEnd],
                          ),
                          semanticLabel: widget.name,
                        ),
                        SizedBox(height: AppSizes.scale(2)),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Skill points',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                  color: metaColor,
                                  fontSize: AppSizes.font(8, min: 8, max: 8),
                                ),
                              ),
                            ),
                            Text(
                              '$currentXp/$requiredXp',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              textDirection: TextDirection.ltr,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                color: pointsColor,
                                fontSize: AppSizes.font(8, min: 8, max: 8),
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: AppSizes.scale(8)),
                  _FoundationAddPointButton(tooltip: '+1', onPressed: widget.onAddPoint),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FoundationAddPointButton extends StatelessWidget {
  const _FoundationAddPointButton({
    required this.tooltip,
    required this.onPressed,
  });

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final buttonBg = isDark
        ? FoundationPalette.foundationSkillDarkIconBackground
        : FoundationPalette.foundationSkillLightIconBackground;
    final buttonBorder = isDark
        ? FoundationPalette.foundationSkillDarkIconBorder
        : FoundationPalette.foundationSkillLightIconBorder;
    final iconColor = isDark
        ? AppColors.foundationSkillDarkIcon
        : FoundationPalette.foundationSkillLightIcon;
    final radius = BorderRadius.circular(AppSizes.scale(10));

    return Tooltip(
      message: tooltip,
      child: Material(
        color: buttonBg,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            width: AppSizes.scale(34),
            height: AppSizes.scale(34),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: buttonBorder),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.add_rounded,
              size: AppSizes.scale(20),
              color: iconColor,
            ),
          ),
        ),
      ),
    );
  }
}