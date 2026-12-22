import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/widgets/app_text_entry_dialog.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/foundation_skills.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/domain/skill_tree_rules.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/services/session_service.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/features/skills/presentation/theme/skills_palette.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/features/foundation/presentation/controllers/foundation_controller.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/features/skills/presentation/widgets/add_skill_sheet.dart';
import 'package:life_game/features/skills/presentation/widgets/skill_page_actions.dart';
import 'package:life_game/features/skills/presentation/widgets/skill_page_progress_widgets.dart';
import 'package:life_game/features/skills/presentation/screens/skill_session_screen.dart';
import 'package:life_game/core/constants/app_label_mappers.dart';
import 'package:life_game/core/constants/app_strings.dart';

class SkillPage extends StatefulWidget {
  const SkillPage({required this.skillId, this.onOpenSkillTree, super.key});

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
      title: strings.skillAddActivity,
      hint: strings.skillActivityHint,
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
      title: strings.skillAddSubskill,
      onSave: (name) async {
        await context.read<FoundationController>().addSubskill(
          rootSkillId: skill.id,
          name: name,
        );
      },
    );
  }

  Future<String?> _askName(BuildContext context, String title, String initial) {
    final strings = AppStrings.instance;
    return AppTextEntryDialog.show(
      context,
      title: title,
      initialValue: initial,
      decoration: InputDecoration(labelText: strings.commonEnterName),
      cancelLabel: strings.commonCancel,
      saveLabel: strings.commonSave,
      textCapitalization: TextCapitalization.sentences,
    );
  }

  Future<void> _renameFoundationSubskill(
    BuildContext context,
    SkillModel skill,
  ) async {
    final name = await _askName(
      context,
      AppStrings.instance.commonRename,
      skill.name,
    );
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    await context.read<FoundationController>().renameSkill(
      skillId: skill.id,
      name: name,
    );
  }

  Future<void> _deleteFoundationSubskill(
    BuildContext context,
    SkillModel skill,
  ) async {
    final strings = AppStrings.instance;
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.commonConfirmDelete),
        content: Text(strings.skillDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(strings.commonDelete),
          ),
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
          settings: RouteSettings(
            name: '/skill-session',
            arguments: createdSession!.id,
          ),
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
          SnackBar(content: Text(AppStrings.instance.sessionError)),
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
      .map(
        (child) =>
            '${child.id}:${child.name}:${child.order}:${child.parentSkillId}:${child.characteristicId}:${child.customActivities.join('\u001f')}:${xpForSkill(child.id)}',
      )
      .join('\u001e');

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    // Subscribe only to this skill's model, XP and child/activity structure.
    // Unrelated Foundation/Profession mutations no longer rebuild this page.
    final foundationSelection = context
        .select<FoundationController, (SkillModel?, int, String)>((controller) {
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
    final professionSelection = context
        .select<ProfessionController, (SkillModel?, int, String)>((controller) {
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
          title: Text(strings.skillPageTitle),
        ),
        body: Center(child: Text(strings.sessionNoActive)),
      );
    }

    final name = AppLabelMappers.skillName(strings, skill, usePresetKey: true);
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
    final isFoundationRoot = isFoundationSkill && skill.isFixedFoundation;
    final professionRoot = skill.kind == SkillKindEnum.profession
        ? SkillTreeRules.rootOf(
            skill,
            context.read<ProfessionController>().skillById,
          )
        : null;
    final professionTreeRoot =
        professionRoot != null &&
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
                        ? SkillsPalette.skillDetailHeroBackground
                        : AppColors.skillTreeNodeLightBackground,
                    borderRadius: BorderRadius.circular(AppSizes.scale(15)),
                    border: Border.all(
                      color: isDark
                          ? SkillsPalette.skillDetailHeroBorder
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
                              ? SkillsPalette.skillDetailMedalBackground
                              : AppColors.professionSkillLightIconBackground,
                          borderRadius: BorderRadius.circular(
                            AppSizes.scale(13),
                          ),
                          border: Border.all(
                            color: isDark
                                ? SkillsPalette.skillDetailMedalBorder
                                : AppColors.professionSkillLightIconBorder,
                          ),
                        ),
                        child: showStrengthArtwork
                            ? ColorFiltered(
                                colorFilter: const ColorFilter.matrix([
                                  0.910008,
                                  0.15444,
                                  0.015552,
                                  0,
                                  -10.24,
                                  0.046008,
                                  1.01844,
                                  0.015552,
                                  0,
                                  -10.24,
                                  0.046008,
                                  0.15444,
                                  0.879552,
                                  0,
                                  -10.24,
                                  0,
                                  0,
                                  0,
                                  1,
                                  0,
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
                                      ? SkillsPalette.skillDetailMedalIcon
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
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: isDark
                                        ? SkillsPalette.skillDetailEyebrow
                                        : SkillsPalette
                                              .skillDetailHistoryGoldLight,
                                    fontSize: AppSizes.font(
                                      8,
                                      min: 8,
                                      max: 9.2,
                                    ),
                                    letterSpacing: 1.7,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            SizedBox(height: AppSizes.s4),
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: isDark
                                        ? SkillsPalette.skillDetailHeroText
                                        : SkillsPalette
                                              .skillDetailHistoryTitleLight,
                                    fontSize: AppSizes.font(
                                      17,
                                      min: 15,
                                      max: 18,
                                    ),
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
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: isDark
                                          ? SkillsPalette.skillDetailSubtitle
                                          : AppColors.foundationIntroMetaLight,
                                      fontSize: AppSizes.font(
                                        10,
                                        min: 10,
                                        max: 10,
                                      ),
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
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: isDark
                                            ? SkillsPalette.skillDetailXpText
                                            : AppColors
                                                  .foundationIntroMetaLight,
                                        fontSize: AppSizes.font(
                                          9,
                                          min: 9,
                                          max: 10,
                                        ),
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                                const Spacer(),
                                Text(
                                  '${(progress * 100).round()}%',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: isDark
                                            ? SkillsPalette.skillDetailXpText
                                            : AppColors
                                                  .foundationIntroMetaLight,
                                        fontSize: AppSizes.font(
                                          9,
                                          min: 9,
                                          max: 10,
                                        ),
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
                            ? SkillsPalette.skillDetailRingDark
                            : SkillsPalette.skillDetailRingLight,
                        trackColor: isDark
                            ? SkillsPalette.skillDetailRingDarkTrack
                            : SkillsPalette.skillDetailRingLightTrack,
                        innerColor: isDark
                            ? SkillsPalette.skillDetailRingDarkCenter
                            : SkillsPalette.skillDetailRingLightCenter,
                        borderColor: isDark
                            ? SkillsPalette.skillDetailRingDarkBorder
                            : AppColors.focusSpendRingBorderLight,
                        borderWidth: AppSizes.scale(1),
                        showGlow: false,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Lv $level',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: isDark
                                      ? SkillsPalette.skillDetailRingDarkText
                                      : SkillsPalette.skillDetailRingLightText,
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
                  FoundationTimerPanel(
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
                          ? SkillsPalette.skillDetailPanelDark
                          : SkillsPalette.skillDetailPanelLight,
                      borderRadius: BorderRadius.circular(AppSizes.scale(14)),
                      border: Border.all(
                        color: isDark
                            ? SkillsPalette.skillDetailPanelDarkBorder
                            : SkillsPalette.skillDetailPanelLightBorder,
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
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
                                      color: isDark
                                          ? AppColors.foundationSectionTitleDark
                                          : AppColors
                                                .foundationSectionTitleLight,
                                      fontSize: AppSizes.font(
                                        12,
                                        min: 11,
                                        max: 12.5,
                                      ),
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.1,
                                    ),
                              ),
                            ),
                            Text(
                              'Choose one',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: isDark
                                        ? AppColors.foundationIntroMetaDark
                                        : AppColors.foundationIntroMetaLight,
                                    fontSize: AppSizes.font(
                                      10,
                                      min: 9,
                                      max: 10.5,
                                    ),
                                  ),
                            ),
                          ],
                        ),
                        SizedBox(height: AppSizes.scale(9)),
                        if (activities.isEmpty)
                          Text(
                            strings.skillActivityHint,
                            style: Theme.of(context).textTheme.bodySmall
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
                              return SkillActivityPill(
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
                        SkillStartButton(
                          label: strings.skillStartSession,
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
                  SkillSectionTitle(
                    title: strings.skillSubskills,
                    action: strings.skillAddSubskill,
                    onAction: () => _addSubskill(context, skill),
                  ),
                  AppSizes.gapH8,
                  ...children.map(
                    (child) => SkillChildTile(
                      skill: child,
                      xp: context.read<FoundationController>().skillXp(
                        child.id,
                      ),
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
                    label: Text(strings.skillTreeTitle),
                  ),
                ],
                SizedBox(height: AppSizes.scale(11)),
                SkillSectionTitle(
                  title: strings.skillHistory,
                  action: isFoundationSkill ? null : strings.skillAddActivity,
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
                          ? SkillsPalette.skillDetailHistoryDark
                          : AppColors.skillDetailHistoryLight,
                      borderRadius: BorderRadius.circular(AppSizes.scale(11)),
                      border: Border.all(
                        color: isDark
                            ? SkillsPalette.skillDetailHistoryDarkBorder
                            : SkillsPalette.skillDetailHistoryLightBorder,
                      ),
                    ),
                    child: Text(
                      strings.skillNoHistory,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
                      child: SkillSessionHistoryTile(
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

  List<_ActivityOption> _activitiesFor(AppStrings strings, SkillModel skill) {
    final result = <_ActivityOption>[];
    if (skill.kind == SkillKindEnum.foundation && skill.isFixedFoundation) {
      for (final preset in FoundationSkills.all) {
        if (preset.systemKey != skill.systemKey) continue;
        result.addAll(
          preset.activities.map(
            (item) => _ActivityOption(
              name: strings.presetName(item.presetKey, item.presetKey),
              key: SkillActivityKey.foundation(
                skill.systemKey!,
                item.presetKey,
              ),
            ),
          ),
        );
        break;
      }
    }
    result.addAll(
      skill.customActivities.map(
        (item) => _ActivityOption(
          name: item,
          key: SkillActivityKey.custom(skill.id, item),
        ),
      ),
    );
    return result;
  }
}

class _ActivityOption {
  const _ActivityOption({required this.name, required this.key});
  final String name;
  final String key;
}
