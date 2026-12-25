import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/models/session_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/features/skills/presentation/theme/skills_palette.dart';
import 'package:life_game/features/skills/presentation/widgets/skill_page_actions.dart';

class SkillChildTile extends StatelessWidget {
  const SkillChildTile({
    super.key,
    required this.skill,
    required this.xp,
    required this.onTap,
    required this.onRename,
    required this.onDelete,
  });
  final SkillModel skill;
  final int xp;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final level = SkillCurve.levelFor(xp);
    final currentLevelXp = SkillCurve.currentLevelXp(xp);
    final xpForNextLevel = SkillCurve.xpRequiredForNextLevel(xp);
    return Padding(
      padding: EdgeInsets.only(bottom: AppSizes.s8),
      child: AppCard(
        padding: EdgeInsets.all(AppSizes.s12),
        onTap: onTap,
        child: Row(
          children: [
            LevelRing(
              value: SkillCurve.progressFor(xp),
              size: AppSizes.ringSizeS,
              child: Text(
                '$level',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            AppSizes.gapW12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    skill.name,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    '$currentLevelXp/$xpForNextLevel XP',
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: context.palette.muted),
                  ),
                ],
              ),
            ),
            AppSizes.gapW8,
            Text(
              strings.xpValue(xp),
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: context.palette.muted),
            ),
            PopupMenuButton<String>(
              position: PopupMenuPosition.under,
              offset: Offset(0, AppSizes.s4),
              icon: Icon(Icons.more_vert_rounded, color: context.palette.muted),
              onSelected: (value) {
                if (value == 'rename') onRename();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (_) => [
                PopupMenuItem<String>(
                  value: 'rename',
                  height: AppSizes.scale(42),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.edit_outlined,
                        size: AppSizes.scale(18),
                        color: context.palette.onSurface.withValues(
                          alpha: 0.85,
                        ),
                      ),
                      SizedBox(width: AppSizes.scale(10)),
                      Flexible(
                        child: Text(
                          strings.commonRename,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: context.palette.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuDivider(height: AppSizes.s8),
                PopupMenuItem<String>(
                  value: 'delete',
                  height: AppSizes.scale(42),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: AppSizes.scale(18),
                        color: Theme.of(context).colorScheme.error,
                      ),
                      SizedBox(width: AppSizes.scale(10)),
                      Flexible(
                        child: Text(
                          strings.commonDelete,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.error,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class SkillSessionHistoryTile extends StatelessWidget {
  const SkillSessionHistoryTile({
    super.key,
    required this.session,
    required this.fallbackTitle,
  });

  final SessionModel session;
  final String fallbackTitle;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final strings = AppStrings.instance;
    final dateLabel = session.dayKey;
    final title =
        (session.activity != null && session.activity!.trim().isNotEmpty)
        ? session.activity!
        : fallbackTitle;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.s10,
        vertical: AppSizes.s8,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? SkillsPalette.skillDetailHistoryDark
            : AppColors.skillDetailHistoryLight,
        borderRadius: BorderRadius.circular(AppSizes.scale(11)),
        border: Border.all(
          color: isDark
              ? SkillsPalette.skillDetailHistoryDarkBorder
              : SkillsPalette.skillDetailHistoryLightBorder,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isDark
                        ? SkillsPalette.skillDetailHistoryTitleDark
                        : SkillsPalette.skillDetailHistoryTitleLight,
                    fontSize: AppSizes.font(10, min: 9.5, max: 10.5),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: AppSizes.scale(2)),
                Text(
                  '$dateLabel · ${strings.minutesValue(session.activeSeconds)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isDark
                        ? AppColors.foundationIntroMetaDark
                        : AppColors.foundationIntroMetaLight,
                    fontSize: AppSizes.font(9, min: 9, max: 10),
                  ),
                ),
              ],
            ),
          ),
          AppSizes.gapW8,
          Text(
            '+${session.skillXp} XP',
            maxLines: 1,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: isDark
                  ? SkillsPalette.skillDetailHistoryGoldDark
                  : SkillsPalette.skillDetailHistoryGoldLight,
              fontSize: AppSizes.font(12, min: 11, max: 12.5),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class FoundationTimerPanel extends StatelessWidget {
  const FoundationTimerPanel({
    super.key,
    required this.level,
    required this.currentLevelXp,
    required this.nextLevelXp,
    required this.remainderSeconds,
    required this.starting,
    required this.onStart,
  });

  final int level;
  final int currentLevelXp;
  final int nextLevelXp;
  final int remainderSeconds;
  final bool starting;
  final VoidCallback? onStart;

  String _formatDuration(int seconds) {
    final safe = seconds < 0 ? 0 : seconds;
    final mins = safe ~/ 60;
    final secs = safe % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final strings = AppStrings.instance;
    final safeRemainder = remainderSeconds
        .clamp(0, EconomyConfig.secondsPerPoint - 1)
        .toInt();
    final nextPointSeconds = EconomyConfig.secondsPerPoint - safeRemainder;
    final ringProgress = safeRemainder / EconomyConfig.secondsPerPoint;

    return Container(
      padding: EdgeInsets.all(AppSizes.s14),
      decoration: BoxDecoration(
        color: palette.cardBackground,
        borderRadius: BorderRadius.circular(AppSizes.scale(15)),
        border: Border.all(color: palette.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: isDark ? 0.24 : 0.08),
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Lv $level · $currentLevelXp / $nextLevelXp Skill XP',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: palette.muted,
              fontSize: AppSizes.font(10, min: 9.5, max: 10.5),
              fontWeight: FontWeight.w500,
            ),
          ),
          AppSizes.gapH12,
          Center(
            child: LevelRing(
              value: ringProgress,
              size: AppSizes.scale(164),
              strokeWidth: AppSizes.scale(10),
              innerInset: AppSizes.scale(16),
              showGlow: false,
              color: palette.gold,
              trackColor: palette.track,
              innerColor: palette.surface,
              borderColor: palette.outline,
              borderWidth: AppSizes.scale(1),
              child: Padding(
                padding: EdgeInsets.all(AppSizes.s8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatDuration(safeRemainder),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.onSurface,
                          fontSize: AppSizes.font(34, min: 28, max: 36),
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      AppSizes.gapH4,
                      Text(
                        '${strings.sessionNextPoint} ${_formatDuration(nextPointSeconds)}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.muted,
                          fontSize: AppSizes.font(9.5, min: 9, max: 10),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AppSizes.gapH12,
          Text(
            'Every 10 minutes of active practice = 1 point',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: palette.muted,
              fontSize: AppSizes.font(10, min: 9, max: 10.5),
              height: 1.35,
            ),
          ),
          AppSizes.gapH12,
          SkillStartButton(
            label: strings.skillStartSession,
            loading: starting,
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}
