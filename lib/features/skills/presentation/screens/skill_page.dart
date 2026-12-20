import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/widgets/app_text_entry_dialog.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/constants/foundation_skills.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/domain/skill_tree_rules.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/session_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/services/session_service.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/features/foundation/presentation/controllers/foundation_controller.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/features/skills/presentation/widgets/add_skill_sheet.dart';
import 'package:life_game/features/skills/presentation/screens/skill_session_screen.dart';
import 'package:life_game/core/constants/app_strings.dart';


class SkillPage extends StatefulWidget {
  const SkillPage({
    required this.skillId,
    this.onOpenSkillTree,
    super.key,
  });

  final String skillId;
  final VoidCallback? onOpenSkillTree;

  @override
  State<SkillPage> createState() => _SkillPageState();
}

class _SkillPageState extends State<SkillPage> {
  String? _selectedActivity;
  String? _selectedActivityKey;
  bool _startingSession = false;

  Future<void> _addActivity(BuildContext context, SkillModel skill) async {
    final strings = AppStrings.instance;
    await AddSkillSheet.show(
      context,
      title: strings.stageThreeText('skill_add_activity'),
      hint: strings.stageThreeText('skill_activity_hint'),
      onSave: (name) async {
        if (skill.kind == SkillKindEnum.foundation) {
          await context.read<FoundationController>().addActivity(
            skillId: skill.id,
            activity: name,
          );
        } else {
          await context.read<ProfessionController>().addActivity(
            skillId: skill.id,
            activity: name,
          );
        }
      },
    );
  }

  Future<void> _addSubskill(BuildContext context, SkillModel skill) async {
    final strings = AppStrings.instance;
    await AddSkillSheet.show(
      context,
      title: strings.stageThreeText('skill_add_subskill'),
      onSave: (name) async {
        await context.read<FoundationController>().addSubskill(
          rootSkillId: skill.id,
          name: name,
        );
      },
    );
  }

  Future<String?> _askName(
      BuildContext context,
      String title,
      String initial,
      ) {
    final strings = AppStrings.instance;
    return AppTextEntryDialog.show(
      context,
      title: title,
      initialValue: initial,
      decoration: InputDecoration(
        labelText: strings.stageThreeText('enter_name'),
      ),
      cancelLabel: strings.stageThreeText('cancel'),
      saveLabel: strings.stageThreeText('save'),
      textCapitalization: TextCapitalization.sentences,
    );
  }

  Future<void> _renameFoundationSubskill(BuildContext context, SkillModel skill) async {
    final name = await _askName(context, AppStrings.instance.stageThreeText('rename'), skill.name);
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    await context.read<FoundationController>().renameSkill(skillId: skill.id, name: name);
  }

  Future<void> _deleteFoundationSubskill(BuildContext context, SkillModel skill) async {
    final strings = AppStrings.instance;
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.stageThreeText('confirm_delete')),
        content: Text(strings.stageThreeText('delete_skill_confirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(strings.stageThreeText('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(strings.stageThreeText('delete'))),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<FoundationController>().deleteSubskill(skill.id);
    }
  }

  Future<void> _startSession(
      BuildContext context,
      SkillModel skill,
      String skillName,
      ) async {
    // Prevent duplicate start requests while Hive/preferences are being saved.
    if (_startingSession || !mounted) return;
    setState(() => _startingSession = true);

    SessionService? sessionService;
    ActiveSkillSession? createdSession;
    ScaffoldMessengerState? messenger;
    try {
      // Capture dependencies before the first await. The page may be removed
      // while startSession is queued behind another serialized mutation.
      sessionService = context.read<SessionService>();
      final navigator = Navigator.of(context);
      messenger = ScaffoldMessenger.maybeOf(context);

      final isFoundationSkill = skill.kind == SkillKindEnum.foundation;
      createdSession = await sessionService.startSession(
        skillId: skill.id,
        activity: isFoundationSkill ? null : _selectedActivity,
        activityKey: isFoundationSkill ? null : _selectedActivityKey,
      );

      // Both the owning page and its Navigator must still be alive. A nested
      // route can keep the Navigator mounted after this page was removed.
      if (!mounted || !navigator.mounted) {
        await sessionService.discardActiveSessionIfMatches(createdSession.id);
        return;
      }

      await navigator.push<SessionCompletion>(
        MaterialPageRoute<SessionCompletion>(
          settings: const RouteSettings(name: '/skill-session'),
          builder: (_) => SkillSessionScreen(
            skillId: skill.id,
            skillName: skillName,
            sessionId: createdSession!.id,
          ),
        ),
      );
      if (mounted) setState(() {});
    } catch (_) {
      // If navigation failed after persistence, clean up only the session
      // created by this invocation; never clear a newer unrelated session.
      if (sessionService != null && createdSession != null) {
        try {
          await sessionService.discardActiveSessionIfMatches(createdSession.id);
        } catch (_) {
          // Preserve the original navigation/start error for the user.
        }
      }
      if (mounted && messenger?.mounted == true) {
        messenger!.showSnackBar(
          SnackBar(
            content: Text(AppStrings.instance.stageThreeText('session_error')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _startingSession = false);
    }
  }

  String _childrenRevision(
      List<SkillModel> children,
      int Function(String skillId) xpForSkill,
      ) => children
      .map((child) =>
  '${child.id}:${child.name}:${child.order}:${child.parentSkillId}:${child.characteristicId}:${child.customActivities.join('\u001f')}:${xpForSkill(child.id)}')
      .join('\u001e');

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final stageThreeText = strings.stageThreeText;
    // Subscribe only to this skill's model, XP and child/activity structure.
    // Unrelated Foundation/Profession mutations no longer rebuild this page.
    final foundationSelection = context.select<FoundationController,
        (SkillModel?, int, String)>((controller) {
      final selectedSkill = controller.skillById(widget.skillId);
      if (selectedSkill == null) return (null, 0, '');
      return (
      selectedSkill,
      controller.skillXp(widget.skillId),
      _childrenRevision(
        controller.childrenOf(widget.skillId),
        controller.skillXp,
      ),
      );
    });
    final professionSelection = context.select<ProfessionController,
        (SkillModel?, int, String)>((controller) {
      final selectedSkill = controller.skillById(widget.skillId);
      if (selectedSkill == null) return (null, 0, '');
      return (
      selectedSkill,
      controller.skillXp(widget.skillId),
      _childrenRevision(
        controller.childrenOf(widget.skillId),
        controller.skillXp,
      ),
      );
    });
    final skill = foundationSelection.$1 ?? professionSelection.$1;
    if (skill == null) {
      return Scaffold(
        backgroundColor: context.palette.background,
        appBar: AppBar(
          backgroundColor: context.palette.background,
          surfaceTintColor: Colors.transparent,
          title: Text(stageThreeText('skill_page')),
        ),
        body: Center(child: Text(stageThreeText('session_no_active'))),
      );
    }

    final name = _skillName(strings, skill);
    // Keep XP and child/activity values connected to their owning controller.
    final isFoundationSkill = skill.kind == SkillKindEnum.foundation;
    final xp = isFoundationSkill
        ? foundationSelection.$2
        : professionSelection.$2;
    final level = SkillCurve.levelFor(xp);
    final progress = SkillCurve.progressFor(xp);
    final currentLevelXp = SkillCurve.currentLevelXp(xp);
    final nextLevelXp = SkillCurve.xpRequiredForNextLevel(xp);
    final history = context.read<SessionService>().historyForSkill(skill.id);
    final activities = isFoundationSkill
        ? const <_ActivityOption>[]
        : _activitiesFor(strings, skill);
    final children = isFoundationSkill
        ? context.read<FoundationController>().childrenOf(skill.id)
        : context.read<ProfessionController>().childrenOf(skill.id);
    final isFoundationRoot =
        isFoundationSkill && skill.isFixedFoundation;
    final professionRoot = skill.kind == SkillKindEnum.profession
        ? SkillTreeRules.rootOf(
      skill,
      context.read<ProfessionController>().skillById,
    )
        : null;
    final professionTreeRoot = professionRoot != null &&
        skill.parentSkillId == null &&
        children.isNotEmpty;
    // V11.4 uses the strength artwork only for the matching Foundation skill.
    // Other skills use the shared icon treatment rather than an unrelated photo.
    final showStrengthArtwork =
        isFoundationSkill && skill.systemKey == 'muscles';
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: palette.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(name)),
      body: ColoredBox(
        color: palette.background,
        child: SafeArea(
          top: false,
          child: AppContentWidth(
            child: ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSizes.scale(15),
                MediaQuery.paddingOf(context).top +
                    AppSizes.appBarHeight +
                    AppSizes.s8,
                AppSizes.scale(15),
                AppSizes.scale(15),
              ),
              children: [
                // V11.4 detail hero: Muscles uses its matching photo;
                // other skills retain a neutral emblem without unrelated artwork.
                Container(
                  padding: EdgeInsets.all(AppSizes.scale(13)),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.skillDetailHeroBackground
                        : AppColors.skillTreeNodeLightBackground,
                    borderRadius: BorderRadius.circular(AppSizes.scale(15)),
                    border: Border.all(
                      color: isDark
                          ? AppColors.skillDetailHeroBorder
                          : AppColors.skillTreeNodeLightBorder,
                      width: AppSizes.borderWidth,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: AppSizes.scale(70),
                        height: AppSizes.scale(70),
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.skillDetailMedalBackground
                              : AppColors.professionSkillLightIconBackground,
                          borderRadius: BorderRadius.circular(AppSizes.scale(13)),
                          border: Border.all(
                            color: isDark
                                ? AppColors.skillDetailMedalBorder
                                : AppColors.professionSkillLightIconBorder,
                          ),
                        ),
                        child: showStrengthArtwork
                            ? ColorFiltered(
                          colorFilter: const ColorFilter.matrix([
                            0.910008, 0.15444, 0.015552, 0, -10.24,
                            0.046008, 1.01844, 0.015552, 0, -10.24,
                            0.046008, 0.15444, 0.879552, 0, -10.24,
                            0, 0, 0, 1, 0,
                          ]),
                          child: Image.asset(
                            AppAssets.artworkFoundationStrength,
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                          ),
                        )
                            : Center(
                          child: AppSvgIcon(
                            isFoundationSkill
                                ? AppAssets.iconFoundation
                                : AppAssets.iconDiamond,
                            size: AppSizes.scale(28),
                            color: isDark
                                ? AppColors.skillDetailMedalIcon
                                : AppColors.professionSkillLightIconColor,
                          ),
                        ),
                      ),
                      AppSizes.gapW12,
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isFoundationSkill
                                  ? 'FOUNDATION SKILL'
                                  : 'PROFESSION SKILL',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.skillDetailEyebrow
                                    : AppColors.skillDetailHistoryGoldLight,
                                fontSize: AppSizes.font(8, min: 8, max: 9.2),
                                letterSpacing: 1.7,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: AppSizes.s4),
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.skillDetailHeroText
                                    : AppColors.skillDetailHistoryTitleLight,
                                fontSize: AppSizes.font(17, min: 15, max: 18),
                                fontWeight: FontWeight.w700,
                                height: 1.15,
                              ),
                            ),
                            if (showStrengthArtwork) ...[
                              SizedBox(height: AppSizes.s4),
                              Text(
                                'Build strength with consistency',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.skillDetailSubtitle
                                      : AppColors.foundationIntroMetaLight,
                                  fontSize: AppSizes.font(10, min: 10, max: 10),
                                ),
                              ),
                            ],
                            SizedBox(height: AppSizes.s8),
                            Row(
                              textDirection: TextDirection.ltr,
                              children: [
                                Text(
                                  '$currentLevelXp / $nextLevelXp XP',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.skillDetailXpText
                                        : AppColors.foundationIntroMetaLight,
                                    fontSize: AppSizes.font(9, min: 9, max: 10),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${(progress * 100).round()}%',
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.skillDetailXpText
                                        : AppColors.foundationIntroMetaLight,
                                    fontSize: AppSizes.font(9, min: 9, max: 10),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      AppSizes.gapW12,
                      LevelRing(
                        value: progress,
                        size: AppSizes.scale(62),
                        strokeWidth: AppSizes.scale(8),
                        innerInset: AppSizes.scale(8),
                        color: isDark
                            ? AppColors.skillDetailRingDark
                            : AppColors.skillDetailRingLight,
                        trackColor: isDark
                            ? AppColors.skillDetailRingDarkTrack
                            : AppColors.skillDetailRingLightTrack,
                        innerColor: isDark
                            ? AppColors.skillDetailRingDarkCenter
                            : AppColors.skillDetailRingLightCenter,
                        borderColor: isDark
                            ? AppColors.skillDetailRingDarkBorder
                            : AppColors.focusSpendRingBorderLight,
                        borderWidth: AppSizes.scale(1),
                        showGlow: false,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Lv $level',
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.skillDetailRingDarkText
                                  : AppColors.skillDetailRingLightText,
                              fontSize: AppSizes.font(10, min: 9, max: 11),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: AppSizes.scale(11)),
                if (isFoundationSkill)
                  _FoundationTimerPanel(
                    level: level,
                    currentLevelXp: currentLevelXp,
                    nextLevelXp: nextLevelXp,
                    remainderSeconds: skill.remainderSeconds,
                    starting: _startingSession,
                    onStart: _startingSession
                        ? null
                        : () => _startSession(context, skill, name),
                  )
                else
                // Activity keys, selection state and session callback are unchanged.
                  Container(
                    padding: EdgeInsets.all(AppSizes.s12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.skillDetailPanelDark
                          : AppColors.skillDetailPanelLight,
                      borderRadius: BorderRadius.circular(AppSizes.scale(14)),
                      border: Border.all(
                        color: isDark
                            ? AppColors.skillDetailPanelDarkBorder
                            : AppColors.skillDetailPanelLightBorder,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Activities linked to $name',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.foundationSectionTitleDark
                                      : AppColors.foundationSectionTitleLight,
                                  fontSize: AppSizes.font(12, min: 11, max: 12.5),
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.1,
                                ),
                              ),
                            ),
                            Text(
                              'Choose one',
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.foundationIntroMetaDark
                                    : AppColors.foundationIntroMetaLight,
                                fontSize: AppSizes.font(10, min: 9, max: 10.5),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: AppSizes.scale(9)),
                        if (activities.isEmpty)
                          Text(
                            stageThreeText('skill_activity_hint'),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                              color: isDark
                                  ? AppColors.foundationIntroMetaDark
                                  : AppColors.foundationIntroMetaLight,
                            ),
                          )
                        else
                          Wrap(
                            spacing: AppSizes.s6,
                            runSpacing: AppSizes.s6,
                            children: activities.map((item) {
                              final selected = _selectedActivityKey == item.key;
                              return _ActivityPill(
                                label: item.name,
                                selected: selected,
                                enabled: !_startingSession,
                                onTap: () => setState(() {
                                  _selectedActivity = item.name;
                                  _selectedActivityKey = item.key;
                                }),
                              );
                            }).toList(),
                          ),
                        SizedBox(height: AppSizes.scale(11)),
                        _SkillStartButton(
                          label: stageThreeText('skill_start_session'),
                          loading: _startingSession,
                          onPressed: _startingSession
                              ? null
                              : () => _startSession(context, skill, name),
                        ),
                      ],
                    ),
                  ),
                if (isFoundationRoot && children.isNotEmpty) ...[
                  AppSizes.gapH24,
                  _SectionTitle(
                    title: stageThreeText('skill_subskills'),
                    action: stageThreeText('skill_add_subskill'),
                    onAction: () => _addSubskill(context, skill),
                  ),
                  AppSizes.gapH8,
                  ...children.map(
                        (child) => _ChildSkillTile(
                      skill: child,
                      xp: context.read<FoundationController>().skillXp(child.id),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SkillPage(skillId: child.id),
                        ),
                      ),
                      onRename: () => _renameFoundationSubskill(context, child),
                      onDelete: () => _deleteFoundationSubskill(context, child),
                    ),
                  ),
                ],
                if (professionTreeRoot && widget.onOpenSkillTree != null) ...[
                  AppSizes.gapH16,
                  OutlinedButton.icon(
                    onPressed: widget.onOpenSkillTree,
                    icon: AppSvgIcon(AppAssets.iconTree, size: AppSizes.iconM),
                    label: Text(stageThreeText('skill_tree')),
                  ),
                ],
                SizedBox(height: AppSizes.scale(11)),
                _SectionTitle(
                  title: stageThreeText('skill_history'),
                  action: isFoundationSkill
                      ? null
                      : stageThreeText('skill_add_activity'),
                  onAction: isFoundationSkill
                      ? null
                      : () => _addActivity(context, skill),
                ),
                SizedBox(height: AppSizes.scale(11)),
                if (history.isEmpty)
                  Container(
                    padding: EdgeInsets.all(AppSizes.s12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.skillDetailHistoryDark
                          : AppColors.skillDetailHistoryLight,
                      borderRadius: BorderRadius.circular(AppSizes.scale(11)),
                      border: Border.all(
                        color: isDark
                            ? AppColors.skillDetailHistoryDarkBorder
                            : AppColors.skillDetailHistoryLightBorder,
                      ),
                    ),
                    child: Text(
                      stageThreeText('skill_no_history'),
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(
                        color: isDark
                            ? AppColors.foundationIntroMetaDark
                            : AppColors.foundationIntroMetaLight,
                      ),
                    ),
                  )
                else
                  ...history.asMap().entries.map(
                        (entry) => Padding(
                      padding: EdgeInsets.only(
                        bottom: entry.key == history.length - 1
                            ? 0
                            : AppSizes.scale(11),
                      ),
                      child: _SessionHistoryTile(
                        session: entry.value,
                        fallbackTitle: name,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _skillName(AppStrings strings, SkillModel skill) {
    if (skill.kind == SkillKindEnum.foundation && skill.systemKey != null) {
      for (final preset in FoundationSkills.all) {
        if (preset.systemKey == skill.systemKey) {
          return strings.presetName(preset.nameKey, skill.name);
        }
      }
      return skill.name;
    }
    return strings.presetName(skill.presetKey, skill.name);
  }

  List<_ActivityOption> _activitiesFor(AppStrings strings, SkillModel skill) {
    final result = <_ActivityOption>[];
    if (skill.kind == SkillKindEnum.foundation && skill.isFixedFoundation) {
      for (final preset in FoundationSkills.all) {
        if (preset.systemKey != skill.systemKey) continue;
        result.addAll(preset.activities.map((item) => _ActivityOption(
          name: strings.presetName(item.presetKey, item.presetKey),
          key: SkillActivityKey.foundation(skill.systemKey!, item.presetKey),
        )));
        break;
      }
    }
    result.addAll(skill.customActivities.map((item) => _ActivityOption(
      name: item,
      key: SkillActivityKey.custom(skill.id, item),
    )));
    return result;
  }
}

class _ActivityOption {
  const _ActivityOption({required this.name, required this.key});
  final String name;
  final String key;
}

class _ActivityPill extends StatelessWidget {
  const _ActivityPill({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? AppColors.skillDetailPillDark
        : AppColors.skillDetailPillLight;
    final text = isDark
        ? (selected ? AppColors.onboardingDarkCycleSelectedForeground : AppColors.skillDetailPillDarkText)
        : (selected ? AppColors.onboardingLightCycleSelectedForeground : AppColors.skillDetailPillLightText);
    final border = isDark
        ? (selected ? AppColors.onboardingDarkCycleSelectedBorder : AppColors.skillDetailPillDarkBorder)
        : (selected ? AppColors.onboardingLightCycleSelectedBorder : AppColors.skillDetailPillLightBorder);

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(99),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minimumInteractiveDimension,
            ),
            child: Center(
              child: Ink(
                decoration: BoxDecoration(
                  color: selected
                      ? (isDark
                      ? AppColors.onboardingDarkCycleSelectedBackground
                      : AppColors.onboardingLightCycleSelectedBackground)
                      : background,
                  border: Border.all(color: border, width: selected ? 1.2 : 1),
                  borderRadius: BorderRadius.circular(99),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.s10,
                  vertical: AppSizes.s6,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: text,
                    fontSize: AppSizes.font(10, min: 9, max: 10.5),
                    fontWeight: FontWeight.w500,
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: isDark
                  ? AppColors.foundationSectionTitleDark
                  : AppColors.foundationSectionTitleLight,
              fontSize: AppSizes.font(12, min: 11, max: 12.5),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
        ),
        if (action != null && onAction != null)
          _DashedActionChip(label: action!, onTap: onAction!),
      ],
    );
  }
}

class _DashedActionChip extends StatelessWidget {
  const _DashedActionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark
        ? AppColors.skillDetailHistoryGoldDark
        : AppColors.skillDetailHistoryGoldLight;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(99),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minimumInteractiveDimension,
            ),
            child: Center(
              child: CustomPaint(
                painter: _DashedPillBorderPainter(color: accent),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSizes.s10,
                    vertical: AppSizes.scale(5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppSvgIcon(
                        AppAssets.iconPlus,
                        size: AppSizes.scale(13),
                        color: accent,
                      ),
                      SizedBox(width: AppSizes.s4),
                      Text(
                        label,
                        style: TextStyle(
                          color: accent,
                          fontSize: AppSizes.font(9, min: 9, max: 10),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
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

class _DashedPillBorderPainter extends CustomPainter {
  const _DashedPillBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(size.height / 2),
        ),
      );
    final paint = Paint()
      ..color = color.withValues(alpha: 0.82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.scale(1.5);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + AppSizes.scale(4), metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += AppSizes.scale(7);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedPillBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _SkillStartButton extends StatelessWidget {
  const _SkillStartButton({
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  final String label;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(AppSizes.scale(12));
    final enabled = onPressed != null && !loading;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: radius,
          child: SizedBox(
            height: AppSizes.minimumInteractiveDimension,
            child: Center(
              child: Ink(
                height: AppSizes.scale(38),
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: isDark
                        ? [
                      AppColors.skillDetailActionDarkStart,
                      AppColors.skillDetailActionDarkEnd,
                    ]
                        : [
                      AppColors.skillDetailActionLightStart,
                      AppColors.skillDetailActionLightEnd,
                    ],
                  ),
                  border: Border.all(
                    color: isDark
                        ? AppColors.skillDetailActionDarkBorder
                        : AppColors.skillDetailActionLightBorder,
                  ),
                  borderRadius: radius,
                  boxShadow: [
                    BoxShadow(
                      color: isDark
                          ? AppColors.focusButtonDarkShadow
                          : AppColors.focusButtonLightShadow,
                      offset: const Offset(0, 5),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: Center(
                  child: loading
                      ? AppButtonLoadingIndicator(
                    color: isDark
                        ? AppColors.skillDetailActionDarkText
                        : AppColors.skillDetailActionLightText,
                    size: AppSizes.scale(17),
                  )
                      : Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.skillDetailActionDarkText
                          : AppColors.skillDetailActionLightText,
                      fontSize: AppSizes.font(12, min: 11.5, max: 12.5),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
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

class _ChildSkillTile extends StatelessWidget {
  const _ChildSkillTile({required this.skill, required this.xp, required this.onTap, required this.onRename, required this.onDelete});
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
            LevelRing(value: SkillCurve.progressFor(xp), size: AppSizes.ringSizeS,
                child: Text('$level', style: Theme.of(context).textTheme.labelLarge)),
            AppSizes.gapW12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(skill.name, style: Theme.of(context).textTheme.titleSmall),
                  Text(
                    '$currentLevelXp/$xpForNextLevel XP',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: context.palette.muted,
                    ),
                  ),
                ],
              ),
            ),
            AppSizes.gapW8,
            Text(
              strings.xpValue(xp),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.palette.muted,
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'rename') onRename();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'rename', child: Text(strings.stageThreeText('rename'))),
                PopupMenuItem(value: 'delete', child: Text(strings.stageThreeText('delete'))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionHistoryTile extends StatelessWidget {
  const _SessionHistoryTile({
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
    final title = (session.activity != null && session.activity!.trim().isNotEmpty)
        ? session.activity!
        : fallbackTitle;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.s10,
        vertical: AppSizes.s8,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.skillDetailHistoryDark
            : AppColors.skillDetailHistoryLight,
        borderRadius: BorderRadius.circular(AppSizes.scale(11)),
        border: Border.all(
          color: isDark
              ? AppColors.skillDetailHistoryDarkBorder
              : AppColors.skillDetailHistoryLightBorder,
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
                  style: TextStyle(
                    color: isDark
                        ? AppColors.skillDetailHistoryTitleDark
                        : AppColors.skillDetailHistoryTitleLight,
                    fontSize: AppSizes.font(10, min: 9.5, max: 10.5),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: AppSizes.scale(2)),
                Text(
                  '$dateLabel · ${strings.minutesValue(session.activeSeconds)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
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
            style: TextStyle(
              color: isDark
                  ? AppColors.skillDetailHistoryGoldDark
                  : AppColors.skillDetailHistoryGoldLight,
              fontSize: AppSizes.font(12, min: 11, max: 12.5),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FoundationTimerPanel extends StatelessWidget {
  const _FoundationTimerPanel({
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stageThreeText = AppStrings.instance.stageThreeText;
    final safeRemainder = remainderSeconds
        .clamp(0, EconomyConfig.secondsPerPoint - 1)
        .toInt();
    final nextPointSeconds = EconomyConfig.secondsPerPoint - safeRemainder;
    final ringProgress = safeRemainder / EconomyConfig.secondsPerPoint;

    return Container(
      padding: EdgeInsets.all(AppSizes.s14),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.skillSessionCardBackground
            : AppColors.skillDetailPanelLight,
        borderRadius: BorderRadius.circular(AppSizes.scale(15)),
        border: Border.all(
          color: isDark
              ? AppColors.skillSessionCardBorder
              : AppColors.skillDetailPanelLightBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? AppColors.skillSessionScrim
                : AppColors.focusButtonLightShadow,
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
            style: TextStyle(
              color: isDark
                  ? AppColors.skillSessionMuted
                  : AppColors.foundationIntroMetaLight,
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
              color: isDark
                  ? AppColors.skillSessionRingProgress
                  : AppColors.skillDetailRingLight,
              trackColor: isDark
                  ? AppColors.skillSessionRingTrack
                  : AppColors.skillDetailRingLightTrack,
              innerColor: isDark
                  ? AppColors.skillSessionRingCenter
                  : AppColors.skillDetailRingLightCenter,
              borderColor: isDark
                  ? AppColors.skillSessionRingBorder
                  : AppColors.focusSpendRingBorderLight,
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
                        style: TextStyle(
                          color: isDark
                              ? AppColors.skillSessionText
                              : AppColors.skillDetailRingLightText,
                          fontSize: AppSizes.font(34, min: 28, max: 36),
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      AppSizes.gapH4,
                      Text(
                        '${stageThreeText('session_next_point')} ${_formatDuration(nextPointSeconds)}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.skillSessionMuted
                              : AppColors.foundationIntroMetaLight,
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
            style: TextStyle(
              color: isDark
                  ? AppColors.skillSessionMuted
                  : AppColors.foundationIntroMetaLight,
              fontSize: AppSizes.font(10, min: 9, max: 10.5),
              height: 1.35,
            ),
          ),
          AppSizes.gapH12,
          _SkillStartButton(
            label: stageThreeText('skill_start_session'),
            loading: starting,
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}