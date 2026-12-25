import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_label_mappers.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/skill_operation_feedback.dart';
import 'package:life_game/features/foundation/presentation/controllers/foundation_controller.dart';
import 'package:life_game/features/foundation/presentation/widgets/add_foundation_skill_card.dart';
import 'package:life_game/features/foundation/presentation/widgets/add_subskill_sheet.dart';
import 'package:life_game/features/foundation/presentation/widgets/foundation_header.dart';
import 'package:life_game/features/foundation/presentation/widgets/foundation_skill_card.dart';
import 'package:life_game/features/foundation/presentation/widgets/foundation_summary_card.dart';
import 'package:life_game/features/home/presentation/widgets/level_up_overlay.dart';

class FoundationScreen extends StatelessWidget {
  const FoundationScreen({super.key});

  Future<void> _addSubskill(
      BuildContext context,
      List<SkillModel> roots, {
        String? initialRootId,
      }) async {
    if (roots.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AppBottomSheetSafeArea(
        child: AddSubskillSheet(roots: roots, initialRootId: initialRootId),
      ),
    );
  }

  Future<void> _addPoint(BuildContext context, SkillModel skill) async {
    await HapticFeedback.lightImpact();
    if (!context.mounted) return;
    try {
      final result = await context.read<FoundationController>().addSkillPoint(
        skill.id,
      );
      if (context.mounted && result.didLevelUp) {
        await LevelUpOverlay.show(context, result);
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(AppStrings.instance.saveFailed)));
      }
    }
  }

  Future<void> _showSkillActions(
      BuildContext context,
      SkillModel skill,
      Offset globalPosition,
      ) async {
    if (skill.isFixedFoundation) return;
    final overlay =
    Overlay.of(context).context.findRenderObject() as RenderBox?;
    await HapticFeedback.mediumImpact();
    if (!context.mounted || overlay == null) return;

    final strings = AppStrings.instance;
    final errorColor = Theme.of(context).colorScheme.error;
    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(globalPosition.dx, globalPosition.dy, 1, 1),
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem<String>(
          value: 'delete',
          height: AppSizes.scale(42),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.delete_outline_rounded,
                size: AppSizes.scale(18),
                color: errorColor,
              ),
              SizedBox(width: AppSizes.scale(10)),
              Flexible(
                child: Text(
                  strings.commonDelete,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: errorColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (selected != 'delete' || !context.mounted) return;
    await _confirmDeleteSkill(context, skill);
  }

  Future<void> _confirmDeleteSkill(
      BuildContext context,
      SkillModel skill,
      ) async {
    final strings = AppStrings.instance;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: Text(strings.commonConfirmDelete),
          content: Text(strings.skillDeleteConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(strings.commonCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(strings.commonDelete),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<FoundationController>().deleteSubskill(skill.id);
    } catch (error) {
      if (context.mounted) {
        SkillOperationFeedback.show(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final controller = context.watch<FoundationController>();
    final roots = controller.rootSkills;

    // Aggregate the displayed root skills and their direct Foundation children.
    // Keep this calculation unchanged to preserve the established progress UI.
    final allSkills = <SkillModel>[
      ...roots,
      for (final root in roots) ...controller.childrenOf(root.id),
    ];
    final skillXpValues = allSkills
        .map((skill) => controller.skillXp(skill.id))
        .toList(growable: false);
    final totalLevel = skillXpValues.isEmpty
        ? 1
        : (skillXpValues.fold<int>(
      0,
          (sum, xp) => sum + SkillCurve.levelFor(xp),
    ) /
        skillXpValues.length)
        .floor();
    final totalProgress = skillXpValues.isEmpty
        ? 0.0
        : skillXpValues.fold<double>(
      0,
          (sum, xp) => sum + SkillCurve.progressFor(xp),
    ) /
        skillXpValues.length;

    return Scaffold(
      appBar: AppBar(title: Text(strings.foundationTitle)),
      body: ColoredBox(
        color: context.palette.background,
        child: SafeArea(
          child: AppContentWidth(
            maxWidth: 520,
            child: ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSizes.scale(12),
                AppSizes.s12,
                AppSizes.scale(12),
                AppSizes.scale(15),
              ),
              children: [
                FoundationIntro(coreSkillCount: allSkills.length),
                SizedBox(height: AppSizes.scale(9)),
                const FoundationHeroBanner(),
                SizedBox(height: AppSizes.scale(12)),
                FoundationSummaryCard(
                  level: totalLevel,
                  progress: totalProgress,
                ),
                SizedBox(height: AppSizes.scale(9)),
                const _FoundationSectionHeading(),
                SizedBox(height: AppSizes.scale(9)),
                for (var index = 0; index < allSkills.length; index++) ...[
                  FoundationSkillCard(
                    skill: allSkills[index],
                    name: AppLabelMappers.skillName(strings, allSkills[index]),
                    onAddPoint: () => _addPoint(context, allSkills[index]),
                    onLongPress: allSkills[index].isFixedFoundation
                        ? null
                        : (position) => _showSkillActions(
                      context,
                      allSkills[index],
                      position,
                    ),
                  ),
                  if (index < allSkills.length - 1)
                    SizedBox(height: AppSizes.scale(7)),
                ],
                if (allSkills.isNotEmpty) SizedBox(height: AppSizes.scale(9)),
                AddFoundationSkillCard(
                  onTap: () => _addSubskill(context, roots),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FoundationSectionHeading extends StatelessWidget {
  const _FoundationSectionHeading();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSizes.s8,
      runSpacing: AppSizes.s4,
      children: [
        Text(
          'Your physical skills',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleSmall?.copyWith(
            color: isDark
                ? AppColors.foundationSectionTitleDark
                : AppColors.foundationSectionTitleLight,
            fontWeight: FontWeight.w700,
            fontSize: AppSizes.font(12, min: 12, max: 12),
          ),
        ),
        Text(
          'Level · Progress',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textDirection: TextDirection.ltr,
          style: textTheme.labelSmall?.copyWith(
            color: isDark
                ? AppColors.foundationIntroMetaDark
                : AppColors.foundationIntroMetaLight,
            fontSize: AppSizes.font(10, min: 10, max: 10),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}