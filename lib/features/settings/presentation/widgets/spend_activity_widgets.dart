import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/settings/presentation/controllers/settings_controller.dart';
import 'package:provider/provider.dart';

class SpendActivityCard extends StatelessWidget {
  const SpendActivityCard({
    required this.item,
    required this.onEdit,
    required this.onArchive,
    super.key,
  });

  final SpendItemModel item;
  final VoidCallback onEdit;
  final VoidCallback onArchive;

  String get _name => item.name;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeBg = isDark
        ? AppColors.skillTreeNodeIconBackground
        : AppColors.professionSkillLightIconBackground;
    final badgeBorder = isDark
        ? AppColors.skillTreeRingDarkBorder
        : AppColors.professionSkillLightIconBorder;
    final iconAccent = isDark
        ? AppColors.foundationSkillDarkIcon
        : AppColors.professionSkillLightIconColor;
    final textPrimary = isDark
        ? AppColors.focusSchulteStatDarkForeground
        : AppColors.skillTreeHeroLightTitle;
    final textMuted = isDark
        ? AppColors.focusMutedDark
        : AppColors.focusMutedLight;
    return AppCard(
      flat: true,
      backgroundColor: context.palette.cardBackground,
      borderColor: context.palette.cardBorder,
      radius: AppSizes.scale(16),
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.s16,
        vertical: AppSizes.s12,
      ),
      child: Row(
        children: [
          Container(
            width: AppSizes.s40,
            height: AppSizes.s40,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(AppSizes.radiusInput),
              border: Border.all(color: badgeBorder),
            ),
            child: Center(
              child: AppSvgIcon(
                AppAssets.iconBolt,
                size: AppSizes.iconM,
                color: iconAccent,
              ),
            ),
          ),
          AppSizes.gapW12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _name,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  strings.lossPerTenMinutes(item.lossPer10Min),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: textMuted),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            iconColor: textMuted,
            position: PopupMenuPosition.under,
            offset: Offset(0, AppSizes.s4),
            onSelected: (value) => value == 'edit' ? onEdit() : onArchive(),
            itemBuilder: (_) => [
              PopupMenuItem<String>(
                value: 'edit',
                height: AppSizes.scale(42),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: AppSizes.scale(18),
                      color: textPrimary,
                    ),
                    SizedBox(width: AppSizes.scale(10)),
                    Flexible(
                      child: Text(
                        strings.edit,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuDivider(height: AppSizes.s8),
              PopupMenuItem<String>(
                value: 'archive',
                height: AppSizes.scale(42),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.archive_outlined,
                      size: AppSizes.scale(18),
                      color: textMuted,
                    ),
                    SizedBox(width: AppSizes.scale(10)),
                    Flexible(
                      child: Text(
                        strings.archive,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: textMuted,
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
    );
  }
}

class SpendActivityDialog extends StatefulWidget {
  const SpendActivityDialog({this.item, super.key});
  final SpendItemModel? item;

  @override
  State<SpendActivityDialog> createState() => _SpendActivityDialogState();
}

class _SpendActivityDialogState extends State<SpendActivityDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _lossController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item?.name ?? '');
    _lossController = TextEditingController(
      text: (widget.item?.lossPer10Min ?? EconomyConfig.spendLossMin)
          .toString(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _lossController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await context.read<SettingsController>().saveActivity(
        id: widget.item?.id,
        name: _nameController.text,
        lossPer10Min: int.parse(_lossController.text),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(AppStrings.instance.saveFailed)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    return AlertDialog(
      title: Text(
        widget.item == null ? strings.addActivity : strings.editActivity,
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(labelText: strings.activityName),
                validator: (value) => value == null || value.trim().isEmpty
                    ? strings.nameRequired
                    : null,
              ),
              AppSizes.gapH12,
              TextFormField(
                controller: _lossController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: strings.lossPerTenMinutesLabel,
                  helperText: strings.lossRangeHint(
                    EconomyConfig.spendLossMin,
                    EconomyConfig.spendLossMax,
                  ),
                ),
                validator: (value) {
                  final number = int.tryParse(value ?? '');
                  if (number == null ||
                      number < EconomyConfig.spendLossMin ||
                      number > EconomyConfig.spendLossMax) {
                    return strings.lossRangeError(
                      EconomyConfig.spendLossMin,
                      EconomyConfig.spendLossMax,
                    );
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          style: _saving
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  disabledBackgroundColor: Theme.of(context)
                      .colorScheme
                      .primary,
                  disabledForegroundColor: Theme.of(context)
                      .colorScheme
                      .onPrimary,
                )
              : null,
          child: _saving
              ? AppButtonLoadingIndicator(
                  color: Theme.of(context).colorScheme.onPrimary,
                  size: AppSizes.scale(18),
                )
              : Text(strings.save),
        ),
      ],
    );
  }
}
