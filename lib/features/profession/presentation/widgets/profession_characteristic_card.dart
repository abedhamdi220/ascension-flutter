import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/models/characteristic_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/features/profession/presentation/screens/skill_tree_screen.dart';
import 'package:life_game/features/profession/presentation/theme/profession_screen_colors.dart';
import 'package:life_game/features/profession/presentation/widgets/profession_skill_widgets.dart';

class ProfessionCharacteristicCard extends StatelessWidget {
  const ProfessionCharacteristicCard({
    required this.characteristic,
    required this.onAddSkill,
    required this.onAddCharacteristic,
    required this.onRename,
    required this.onDelete,
    required this.onRenameSkill,
    required this.onDeleteSkill,
    super.key,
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
        ? ProfessionScreenColors.professionGroupDarkBackground
        : ProfessionScreenColors.professionGroupLightBackground;
    final groupBorder = isDark
        ? ProfessionScreenColors.professionGroupDarkBorder
        : ProfessionScreenColors.professionGroupLightBorder;
    final groupTitle = isDark
        ? ProfessionScreenColors.professionGroupDarkTitle
        : ProfessionScreenColors.professionGroupLightTitle;
    final groupMeta = isDark
        ? ProfessionScreenColors.professionGroupDarkMeta
        : ProfessionScreenColors.professionGroupLightMeta;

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
              ProfessionOptionsMenu(
                tooltip: strings.stageThreeText('profession_characteristics'),
                size: 30,
                items: [
                  ProfessionMenuOption(
                    value: 'add_skill',
                    label: strings.stageThreeText('profession_add_skill'),
                    icon: Icons.add_rounded,
                  ),
                  ProfessionMenuOption(
                    value: 'add_characteristic',
                    label: strings.stageThreeText('profession_add_characteristic'),
                    icon: Icons.playlist_add_rounded,
                  ),
                  const ProfessionMenuOption.divider(),
                  ProfessionMenuOption(
                    value: 'rename',
                    label: strings.stageThreeText('rename'),
                    icon: Icons.edit_outlined,
                  ),
                  ProfessionMenuOption(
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
                  ProfessionAddSkillButton(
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
                    return ProfessionSkillTile(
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
              child: ProfessionAddSkillButton(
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
