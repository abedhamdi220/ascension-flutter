import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/widgets/app_text_entry_dialog.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/models/characteristic_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/app_progress_bar.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/features/skills/presentation/widgets/add_skill_sheet.dart';
import 'package:life_game/features/skills/presentation/screens/skill_page.dart';
import 'package:life_game/features/profession/presentation/screens/skill_tree_screen.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/widgets/skill_operation_feedback.dart';

class ProfessionScreen extends StatelessWidget {
  const ProfessionScreen({super.key});

  Future<void> _runAction(
      BuildContext context,
      Future<void> Function() action,
      ) async {
    try {
      await action();
    } catch (error) {
      if (!context.mounted) return;
      SkillOperationFeedback.show(context, error);
    }
  }

  Future<String?> _askName(BuildContext context, String title) {
    final strings = AppStrings.instance;
    return AppTextEntryDialog.show(
      context,
      title: title,
      decoration: InputDecoration(
        hintText: strings.stageThreeText('enter_name'),
      ),
      cancelLabel: strings.stageThreeText('cancel'),
      saveLabel: strings.stageThreeText('save'),
      textCapitalization: TextCapitalization.sentences,
    );
  }

  Future<void> _addCharacteristic(BuildContext context) async {
    final name = await _askName(context, AppStrings.instance.stageThreeText('profession_add_characteristic'));
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    await context.read<ProfessionController>().addCharacteristic(name);
  }

  Future<void> _renameCharacteristic(BuildContext context, CharacteristicModel item) async {
    final name = await _askName(context, AppStrings.instance.stageThreeText('rename'));
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    await context.read<ProfessionController>().renameCharacteristic(item.id, name);
  }

  Future<void> _renameSkill(BuildContext context, SkillModel skill) async {
    final name = await _askName(context, AppStrings.instance.stageThreeText('rename'));
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    await context.read<ProfessionController>().renameSkill(skill.id, name);
  }

  Future<void> _deleteSkill(BuildContext context, SkillModel skill) async {
    final strings = AppStrings.instance;
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.stageThreeText('confirm_delete')),
        content: Text(strings.stageThreeText('delete_skill_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.stageThreeText('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(strings.stageThreeText('delete')),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<ProfessionController>().deleteSkill(skill.id);
    }
  }

  Future<void> _deleteCharacteristic(BuildContext context, CharacteristicModel item) async {
    final strings = AppStrings.instance;
    final confirm = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.stageThreeText('confirm_delete')),
        content: Text(strings.stageThreeText('delete_characteristic_confirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(strings.stageThreeText('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(strings.stageThreeText('delete'))),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      await context.read<ProfessionController>().deleteCharacteristic(item.id);
    }
  }

  Future<void> _addSkill(BuildContext context, String characteristicId) async {
    final controller = context.read<ProfessionController>();
    await AddSkillSheet.show(
      context,
      title: AppStrings.instance.stageThreeText('profession_add_skill'),
      onSave: (name) async {
        await controller.addSkill(
          characteristicId: characteristicId,
          name: name,
        );
      },
      onAddCharacteristic: () => _addCharacteristic(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final controller = context.watch<ProfessionController>();
    final profession = controller.profession;
    if (profession == null) return const SizedBox.shrink();
    final title = strings.presetName(profession.presetKey, profession.name);
    final characteristics = controller.characteristics;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: strings.stageThreeText('profession_add_characteristic'),
            onPressed: () => _runAction(
              context,
                  () => _addCharacteristic(context),
            ),
            icon: AppSvgIcon(AppAssets.iconPlus, size: AppSizes.iconM),
          ),
        ],
      ),
      body: ColoredBox(
        color: context.palette.background,
        child: SafeArea(
          top: false,
          child: AppContentWidth(
            child: ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSizes.s16,
                AppSizes.s8,
                AppSizes.s16,
                AppSizes.s24,
              ),
              children: [
                _ProfessionOverviewHero(
                  professionName: title,
                  presetKey: profession.presetKey,
                  level: controller.overallLevel,
                  progress: controller.overallProgress,
                  characteristicCount: characteristics.length,
                  skillCount: characteristics.fold<int>(
                    0,
                        (count, item) => count + controller.skillsFor(item.id).length,
                  ),
                ),
                AppSizes.gapH12,
                if (characteristics.isEmpty)
                  AppCard(
                    child: Column(
                      children: [
                        Text(strings.stageThreeText('profession_no_characteristics')),
                        AppSizes.gapH8,
                        FilledButton.icon(
                          onPressed: () => _runAction(
                            context,
                                () => _addCharacteristic(context),
                          ),
                          icon: AppSvgIcon(AppAssets.iconPlus, size: AppSizes.iconM),
                          label: Text(strings.stageThreeText('profession_add_characteristic')),
                        ),
                      ],
                    ),
                  ),
                ...characteristics.map((item) => Padding(
                  padding: EdgeInsets.only(bottom: AppSizes.scale(11)),
                  child: _CharacteristicCard(
                    characteristic: item,
                    onAddSkill: () => _runAction(
                      context,
                          () => _addSkill(context, item.id),
                    ),
                    onAddCharacteristic: () => _runAction(
                      context,
                          () => _addCharacteristic(context),
                    ),
                    onRename: () => _runAction(
                      context,
                          () => _renameCharacteristic(context, item),
                    ),
                    onDelete: () => _runAction(
                      context,
                          () => _deleteCharacteristic(context, item),
                    ),
                    onRenameSkill: (skill) => _runAction(
                      context,
                          () => _renameSkill(context, skill),
                    ),
                    onDeleteSkill: (skill) => _runAction(
                      context,
                          () => _deleteSkill(context, skill),
                    ),
                  ),
                )),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfessionOverviewHero extends StatelessWidget {
  const _ProfessionOverviewHero({
    required this.professionName,
    required this.presetKey,
    required this.level,
    required this.progress,
    required this.characteristicCount,
    required this.skillCount,
  });

  final String professionName;
  final String? presetKey;
  final int level;
  final double progress;
  final int characteristicCount;
  final int skillCount;

  String get _iconAsset => switch (presetKey) {
    'tour_guide' => AppAssets.iconProfessionCompass,
    'programmer' => AppAssets.iconProfessionCode,
    'designer' => AppAssets.iconProfessionPen,
    'entrepreneur' => AppAssets.iconProfessionBriefcase,
    'doctor' => AppAssets.iconProfessionMedical,
    'engineer' => AppAssets.iconProfessionRuler,
    _ => AppAssets.iconBusiness,
  };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final heroTitleColor = isDark
        ? AppColors.professionOverviewHeroDarkTitle
        : AppColors.professionOverviewHeroLightTitle;
    final heroBorder = isDark
        ? AppColors.professionOverviewHeroDarkBorder
        : AppColors.professionOverviewHeroLightBorder;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.s12,
        vertical: AppSizes.s10,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSizes.scale(15)),
        color: isDark
            ? null
            : AppColors.professionOverviewHeroLightBackground,
        gradient: isDark
            ? AppColors.professionOverviewHeroDarkGradient
            : null,
        border: Border.all(color: heroBorder),
      ),
      child: Row(
        children: [
          Container(
            width: AppSizes.scale(52),
            height: AppSizes.scale(52),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.professionOverviewHeroIconBackground,
              borderRadius: BorderRadius.circular(AppSizes.scale(14)),
              border: Border.all(
                color: AppColors.professionOverviewHeroIconBorder,
              ),
            ),
            child: AppSvgIcon(
              _iconAsset,
              size: AppSizes.scale(22),
              color: AppColors.professionOverviewHeroIconColor,
            ),
          ),
          AppSizes.gapW10,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'PROFESSION · ${professionName.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: isDark
                        ? AppColors.professionOverviewHeroEyebrow
                        : AppColors.professionOverviewHeroLightEyebrow,
                    fontSize: 8,
                    letterSpacing: 1.7,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                AppSizes.gapH4,
                Text(
                  'Professional Growth',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: heroTitleColor,
                    fontSize: 15,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                AppSizes.gapH4,
                Text(
                  '$characteristicCount characteristics · $skillCount skills',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: isDark
                        ? AppColors.professionOverviewHeroSubtitle
                        : AppColors.professionOverviewHeroLightSubtitle,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          AppSizes.gapW8,
          Container(
            foregroundDecoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.professionOverviewRingBorder,
                width: AppSizes.scale(2),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.professionOverviewRingHalo,
                  blurRadius: AppSizes.scale(0),
                  spreadRadius: AppSizes.scale(2),
                ),
              ],
            ),
            child: LevelRing(
              value: progress,
              size: AppSizes.scale(66),
              strokeWidth: AppSizes.scale(8),
              innerInset: AppSizes.scale(8),
              color: AppColors.professionOverviewRingColor,
              trackColor: AppColors.professionOverviewRingTrack,
              innerColor: AppColors.professionOverviewRingCenter,
              showGlow: false,
              child: Text(
                'Lv $level',
                maxLines: 1,
                style: textTheme.labelMedium?.copyWith(
                  color: AppColors.professionOverviewRingText,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CharacteristicCard extends StatelessWidget {
  const _CharacteristicCard({
    required this.characteristic,
    required this.onAddSkill,
    required this.onAddCharacteristic,
    required this.onRename,
    required this.onDelete,
    required this.onRenameSkill,
    required this.onDeleteSkill,
  });

  final CharacteristicModel characteristic;
  final VoidCallback onAddSkill;
  final VoidCallback onAddCharacteristic;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final ValueChanged<SkillModel> onRenameSkill;
  final ValueChanged<SkillModel> onDeleteSkill;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final skills = context.watch<ProfessionController>().skillsFor(
      characteristic.id,
    );
    final title = strings.presetName(
      characteristic.presetKey,
      characteristic.name,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final groupBackground = isDark
        ? AppColors.professionGroupDarkBackground
        : AppColors.professionGroupLightBackground;
    final groupBorder = isDark
        ? AppColors.professionGroupDarkBorder
        : AppColors.professionGroupLightBorder;
    final groupTitle = isDark
        ? AppColors.professionGroupDarkTitle
        : AppColors.professionGroupLightTitle;
    final groupMeta = isDark
        ? AppColors.professionGroupDarkMeta
        : AppColors.professionGroupLightMeta;

    return Container(
      padding: EdgeInsets.all(AppSizes.scale(9)),
      decoration: BoxDecoration(
        color: groupBackground,
        borderRadius: BorderRadius.circular(AppSizes.scale(14)),
        border: Border.all(color: groupBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: groupTitle,
                    fontSize: 12,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AppSizes.gapW8,
              Text(
                '${skills.length} skills',
                maxLines: 1,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: groupMeta,
                  fontSize: 10,
                ),
              ),
              AppSizes.gapW8,
              _ProfessionOptionsMenu(
                tooltip: strings.stageThreeText('profession_characteristics'),
                size: 30,
                items: [
                  _ProfessionMenuOption(
                    value: 'add_skill',
                    label: strings.stageThreeText('profession_add_skill'),
                    icon: Icons.add_rounded,
                  ),
                  _ProfessionMenuOption(
                    value: 'add_characteristic',
                    label: strings.stageThreeText('profession_add_characteristic'),
                    icon: Icons.playlist_add_rounded,
                  ),
                  const _ProfessionMenuOption.divider(),
                  _ProfessionMenuOption(
                    value: 'rename',
                    label: strings.stageThreeText('rename'),
                    icon: Icons.edit_outlined,
                  ),
                  _ProfessionMenuOption(
                    value: 'delete',
                    label: strings.stageThreeText('delete'),
                    icon: Icons.delete_outline,
                    isDestructive: true,
                  ),
                ],
                onSelected: (action) {
                  switch (action) {
                    case 'add_skill':
                      onAddSkill();
                      return;
                    case 'add_characteristic':
                      onAddCharacteristic();
                      return;
                    case 'rename':
                      onRename();
                      return;
                    case 'delete':
                      onDelete();
                      return;
                  }
                },
              ),
            ],
          ),
          SizedBox(height: AppSizes.scale(8)),
          if (skills.isEmpty)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppSizes.scale(10),
                vertical: AppSizes.scale(10),
              ),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.professionSkillDarkBackground
                    : AppColors.professionSkillLightBackground,
                borderRadius: BorderRadius.circular(AppSizes.scale(11)),
                border: Border.all(
                  color: isDark
                      ? AppColors.professionSkillDarkBorder
                      : AppColors.professionSkillLightBorder,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.stageThreeText('profession_empty_skills'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: groupMeta,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  AppSizes.gapW8,
                  _AddSkillInlineButton(
                    label: strings.stageThreeText('profession_add_skill'),
                    onTap: onAddSkill,
                  ),
                ],
              ),
            )
          else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context)
                    .scale(1)
                    .clamp(1.0, 1.55)
                    .toDouble();
                final columns = constraints.maxWidth < 280 || textScale > 1.25
                    ? 1
                    : 2;
                final extent = (60 * textScale)
                    .clamp(60.0, 92.0)
                    .toDouble();
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: skills.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: AppSizes.s6,
                    mainAxisSpacing: AppSizes.s6,
                    mainAxisExtent: extent,
                  ),
                  itemBuilder: (context, index) {
                    final skill = skills[index];
                    return _ProfessionSkillTile(
                      skill: skill,
                      onRename: () => onRenameSkill(skill),
                      onDelete: () => onDeleteSkill(skill),
                      onOpenTree: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SkillTreeScreen(rootSkillId: skill.id),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            SizedBox(height: AppSizes.scale(8)),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _AddSkillInlineButton(
                label: strings.stageThreeText('profession_add_skill'),
                onTap: onAddSkill,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _professionSkillIconAsset(String name) {
  final normalized = name.toLowerCase();
  if (normalized.contains('story') ||
      normalized.contains('narrat') ||
      normalized.contains('language') ||
      normalized.contains('writing')) {
    return AppAssets.iconBookOpen;
  }
  if (normalized.contains('design') ||
      normalized.contains('typography') ||
      normalized.contains('layout') ||
      normalized.contains('drawing')) {
    return AppAssets.iconProfessionPen;
  }
  if (normalized.contains('data') ||
      normalized.contains('system') ||
      normalized.contains('program') ||
      normalized.contains('api') ||
      normalized.contains('debug')) {
    return AppAssets.iconProfessionCode;
  }
  if (normalized.contains('heart') ||
      normalized.contains('cardio') ||
      normalized.contains('health') ||
      normalized.contains('medical')) {
    return AppAssets.iconHeart;
  }
  if (normalized.contains('muscle') ||
      normalized.contains('strength') ||
      normalized.contains('weight') ||
      normalized.contains('training')) {
    return AppAssets.foundationDumbbell;
  }
  if (normalized.contains('flex') ||
      normalized.contains('yoga') ||
      normalized.contains('mobility')) {
    return AppAssets.iconWind;
  }
  if (normalized.contains('business') ||
      normalized.contains('sales') ||
      normalized.contains('finance') ||
      normalized.contains('leadership')) {
    return AppAssets.iconChart;
  }
  if (normalized.contains('guide') ||
      normalized.contains('history') ||
      normalized.contains('culture') ||
      normalized.contains('travel')) {
    return AppAssets.iconProfessionCompass;
  }
  if (normalized.contains('project') ||
      normalized.contains('management') ||
      normalized.contains('planning')) {
    return AppAssets.iconCalendar;
  }
  return AppAssets.iconSparkle;
}

class _ProfessionSkillTile extends StatelessWidget {
  const _ProfessionSkillTile({
    required this.skill,
    required this.onRename,
    required this.onDelete,
    required this.onOpenTree,
  });

  final SkillModel skill;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onOpenTree;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final controller = context.watch<ProfessionController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tileBackground = isDark
        ? AppColors.professionSkillDarkBackground
        : AppColors.professionSkillLightBackground;
    final tileBorder = isDark
        ? AppColors.professionSkillDarkBorder
        : AppColors.professionSkillLightBorder;
    final titleColor = isDark
        ? AppColors.professionSkillDarkTitle
        : AppColors.professionSkillLightTitle;
    final metaColor = isDark
        ? AppColors.professionSkillDarkMeta
        : AppColors.professionSkillLightMeta;
    final valueColor = isDark
        ? AppColors.professionSkillDarkValue
        : AppColors.professionSkillLightValue;
    final glyphBackground = isDark
        ? AppColors.professionSkillDarkIconBackground
        : AppColors.professionSkillLightIconBackground;
    final glyphBorder = isDark
        ? AppColors.professionSkillDarkIconBorder
        : AppColors.professionSkillLightIconBorder;
    final glyphColor = isDark
        ? AppColors.professionSkillDarkIconColor
        : AppColors.professionSkillLightIconColor;
    final progressTrack = isDark
        ? AppColors.professionSkillDarkTrack
        : AppColors.professionSkillLightTrack;
    final xp = controller.skillXp(skill.id);
    final isTreeRoot = skill.parentSkillId == null;
    final title = strings.presetName(skill.presetKey, skill.name);
    final iconAsset = _professionSkillIconAsset(skill.name);
    final level = SkillCurve.levelFor(xp);
    final progress = SkillCurve.progressFor(xp);
    final progressOutOfHundred = (progress * 100).round();

    return Tooltip(
      message: '$title · ${strings.xpValue(xp)}',
      child: Material(
        color: tileBackground,
        borderRadius: BorderRadius.circular(AppSizes.scale(11)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SkillPage(skillId: skill.id),
            ),
          ),
          borderRadius: BorderRadius.circular(AppSizes.scale(11)),
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minimumInteractiveDimension,
            ),
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSizes.scale(8),
              AppSizes.scale(7),
              AppSizes.scale(4),
              AppSizes.scale(7),
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSizes.scale(11)),
              border: Border.all(color: tileBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: AppSizes.scale(22),
                  height: AppSizes.scale(22),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: glyphBackground,
                    borderRadius: BorderRadius.circular(AppSizes.scale(7)),
                    border: Border.all(color: glyphBorder),
                  ),
                  child: AppSvgIcon(
                    iconAsset,
                    size: AppSizes.scale(13),
                    color: glyphColor,
                  ),
                ),
                AppSizes.gapW6,
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: titleColor,
                          fontSize: 10,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Level $level',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: metaColor,
                                fontSize: 9,
                              ),
                            ),
                          ),
                          Text(
                            '$progressOutOfHundred/100',
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: valueColor,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      AppProgressBar(
                        value: progress,
                        height: AppSizes.scale(3),
                        trackColor: progressTrack,
                        gradient: const LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            AppColors.professionSkillProgressStart,
                            AppColors.professionSkillProgressEnd,
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: AppSizes.scale(2)),
                _ProfessionOptionsMenu(
                  tooltip: strings.stageThreeText('rename'),
                  size: 24,
                  showBorder: false,
                  items: [
                    if (isTreeRoot)
                      _ProfessionMenuOption(
                        value: 'tree',
                        label: strings.stageThreeText('skill_tree'),
                        icon: Icons.account_tree_outlined,
                      ),
                    _ProfessionMenuOption(
                      value: 'rename',
                      label: strings.stageThreeText('rename'),
                      icon: Icons.edit_outlined,
                    ),
                    _ProfessionMenuOption(
                      value: 'delete',
                      label: strings.stageThreeText('delete'),
                      icon: Icons.delete_outline,
                      isDestructive: true,
                    ),
                  ],
                  onSelected: (action) {
                    switch (action) {
                      case 'tree':
                        onOpenTree();
                        return;
                      case 'rename':
                        onRename();
                        return;
                      case 'delete':
                        onDelete();
                        return;
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
class _AddSkillInlineButton extends StatelessWidget {
  const _AddSkillInlineButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark
        ? AppColors.professionSkillDarkIconBackground
        : AppColors.professionSkillLightIconBackground;
    final border = isDark
        ? AppColors.professionSkillDarkIconBorder
        : AppColors.professionSkillLightIconBorder;
    final fg = isDark
        ? AppColors.professionSkillDarkIconColor
        : AppColors.professionSkillLightIconColor;
    final radius = BorderRadius.circular(AppSizes.scale(9));

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: RoundedRectangleBorder(borderRadius: radius),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSizes.scale(10),
            vertical: AppSizes.scale(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: AppSizes.scale(14), color: fg),
              SizedBox(width: AppSizes.scale(4)),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfessionMenuOption {
  const _ProfessionMenuOption({
    required this.value,
    required this.label,
    required this.icon,
    this.isDestructive = false,
  }) : isDivider = false;

  const _ProfessionMenuOption.divider()
      : value = '',
        label = '',
        icon = Icons.more_horiz,
        isDestructive = false,
        isDivider = true;

  final String value;
  final String label;
  final IconData icon;
  final bool isDestructive;
  final bool isDivider;
}

class _ProfessionOptionsMenu extends StatelessWidget {
  const _ProfessionOptionsMenu({
    required this.tooltip,
    required this.items,
    required this.onSelected,
    this.size = 30,
    this.showBorder = true,
  });

  final String tooltip;
  final List<_ProfessionMenuOption> items;
  final ValueChanged<String> onSelected;
  final double size;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final buttonBg = showBorder
        ? (isDark
        ? AppColors.professionSkillDarkIconBackground
        : AppColors.professionSkillLightIconBackground)
        : Colors.transparent;
    final buttonBorder = isDark
        ? AppColors.professionSkillDarkIconBorder
        : AppColors.professionSkillLightIconBorder;
    final iconColor = isDark
        ? AppColors.professionSkillDarkIconColor
        : AppColors.professionSkillLightIconColor;
    final menuBg = isDark
        ? AppColors.professionGroupDarkBackground
        : AppColors.professionGroupLightBackground;
    final menuBorder = isDark
        ? AppColors.professionGroupDarkBorder
        : AppColors.professionGroupLightBorder;
    final textColor = isDark
        ? AppColors.professionGroupDarkTitle
        : AppColors.professionGroupLightTitle;
    final errorColor = Theme.of(context).colorScheme.error;

    return PopupMenuButton<String>(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      elevation: 8,
      color: menuBg,
      offset: Offset(0, AppSizes.scale(size + 4)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.scale(12)),
        side: BorderSide(color: menuBorder),
      ),
      onSelected: onSelected,
      itemBuilder: (_) => items
          .map<PopupMenuEntry<String>>((item) {
        if (item.isDivider) {
          return const PopupMenuDivider(height: 8);
        }
        return PopupMenuItem<String>(
          value: item.value,
          height: AppSizes.scale(42),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                item.icon,
                size: AppSizes.scale(17),
                color: item.isDestructive ? errorColor : iconColor,
              ),
              SizedBox(width: AppSizes.scale(10)),
              Flexible(
                child: Text(
                  item.label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: item.isDestructive ? errorColor : textColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        );
      })
          .toList(growable: false),
      child: Container(
        width: AppSizes.scale(size),
        height: AppSizes.scale(size),
        decoration: BoxDecoration(
          color: buttonBg,
          borderRadius: BorderRadius.circular(AppSizes.scale(8)),
          border: showBorder ? Border.all(color: buttonBorder) : null,
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.more_vert_rounded,
          size: AppSizes.scale(showBorder ? 17 : 16),
          color: iconColor,
        ),
      ),
    );
  }
}