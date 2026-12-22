import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/models/characteristic_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/app_text_entry_dialog.dart';
import 'package:life_game/core/widgets/skill_operation_feedback.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/features/profession/presentation/widgets/profession_characteristic_card.dart';
import 'package:life_game/features/profession/presentation/widgets/profession_overview_hero.dart';
import 'package:life_game/features/skills/presentation/widgets/add_skill_sheet.dart';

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
      decoration: InputDecoration(hintText: strings.commonEnterName),
      cancelLabel: strings.commonCancel,
      saveLabel: strings.commonSave,
      textCapitalization: TextCapitalization.sentences,
    );
  }

  Future<void> _addCharacteristic(BuildContext context) async {
    final name = await _askName(
      context,
      AppStrings.instance.stageThreeText('profession_add_characteristic'),
    );
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    await context.read<ProfessionController>().addCharacteristic(name);
  }

  Future<void> _renameCharacteristic(
    BuildContext context,
    CharacteristicModel item,
  ) async {
    final name = await _askName(context, AppStrings.instance.commonRename);
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    await context.read<ProfessionController>().renameCharacteristic(
      item.id,
      name,
    );
  }

  Future<void> _renameSkill(BuildContext context, SkillModel skill) async {
    final name = await _askName(context, AppStrings.instance.commonRename);
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    await context.read<ProfessionController>().renameSkill(skill.id, name);
  }

  Future<void> _deleteSkill(BuildContext context, SkillModel skill) async {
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
      await context.read<ProfessionController>().deleteSkill(skill.id);
    }
  }

  Future<void> _deleteCharacteristic(
    BuildContext context,
    CharacteristicModel item,
  ) async {
    final strings = AppStrings.instance;
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.commonConfirmDelete),
        content: Text(strings.stageThreeText('delete_characteristic_confirm')),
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
      await context.read<ProfessionController>().deleteCharacteristic(item.id);
    }
  }

  Future<void> _addSkill(BuildContext context, String characteristicId) async {
    final controller = context.read<ProfessionController>();
    await AddSkillSheet.show(
      context,
      title: AppStrings.instance.professionAddSkill,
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
            onPressed: () =>
                _runAction(context, () => _addCharacteristic(context)),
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
                ProfessionOverviewHero(
                  professionName: title,
                  presetKey: profession.presetKey,
                  level: controller.overallLevel,
                  progress: controller.overallProgress,
                  characteristicCount: characteristics.length,
                  skillCount: characteristics.fold<int>(
                    0,
                    (count, item) =>
                        count + controller.skillsFor(item.id).length,
                  ),
                ),
                AppSizes.gapH12,
                if (characteristics.isEmpty)
                  AppCard(
                    child: Column(
                      children: [
                        Text(
                          strings.stageThreeText(
                            'profession_no_characteristics',
                          ),
                        ),
                        AppSizes.gapH8,
                        FilledButton.icon(
                          onPressed: () => _runAction(
                            context,
                            () => _addCharacteristic(context),
                          ),
                          icon: AppSvgIcon(
                            AppAssets.iconPlus,
                            size: AppSizes.iconM,
                          ),
                          label: Text(
                            strings.stageThreeText(
                              'profession_add_characteristic',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ...characteristics.map(
                  (item) => Padding(
                    padding: EdgeInsets.only(bottom: AppSizes.scale(11)),
                    child: ProfessionCharacteristicCard(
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
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
