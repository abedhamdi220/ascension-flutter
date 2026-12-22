import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_focus_action_buttons.dart';
import 'package:life_game/features/focus/presentation/widgets/focus_panel.dart';
import 'package:life_game/features/focus/presentation/widgets/focus_shared_widgets.dart';
import 'package:life_game/features/settings/presentation/controllers/settings_controller.dart';

class AddSpendItemSheet extends StatefulWidget {
  const AddSpendItemSheet({super.key});

  @override
  State<AddSpendItemSheet> createState() => _AddSpendItemSheetState();
}

class _AddSpendItemSheetState extends State<AddSpendItemSheet> {
  final _nameController = TextEditingController();
  final _lossController = TextEditingController(text: '7');
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _lossController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    final loss = int.tryParse(_lossController.text.trim());
    if (name.isEmpty ||
        loss == null ||
        loss < EconomyConfig.spendLossMin ||
        loss > EconomyConfig.spendLossMax) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.instance.spendAddInvalidInput)),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      // Reuse the settings mutation path so custom activities have one writer.
      await context.read<SettingsController>().saveActivity(
        name: name,
        lossPer10Min: loss,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final previewLossRate = int.tryParse(_lossController.text.trim()) ?? 7;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSizes.s16,
        AppSizes.s10,
        AppSizes.s16,
        MediaQuery.viewInsetsOf(context).bottom + AppSizes.s16,
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FocusSheetHandle(),
            AppSizes.gapH12,
            Text(
              AppStrings.instance.spendAddNewActivity,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            AppSizes.gapH16,
            _FormFieldLabel(label: 'Name'),
            AppSizes.gapH8,
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontSize: 15, color: palette.onSurface),
              decoration: InputDecoration(
                hintText: 'Activity name',
                hintStyle: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: palette.muted, fontSize: 15),
                isDense: true,
                border: _addSpendInputBorder(context),
                enabledBorder: _addSpendInputBorder(context),
                focusedBorder: _addSpendInputBorder(context, focused: true),
                errorBorder: _addSpendInputBorder(context, error: true),
                focusedErrorBorder: _addSpendInputBorder(
                  context,
                  focused: true,
                  error: true,
                ),
              ),
            ),
            AppSizes.gapH12,
            _FormFieldLabel(label: 'Attention loss per 10 minutes'),
            AppSizes.gapH8,
            _LossRateField(
              controller: _lossController,
              onChanged: () => setState(() {}),
            ),
            AppSizes.gapH12,
            FocusPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    AppStrings.instance.spendAddExampleLabel,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: palette.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  AppSizes.gapH4,
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: '30 minutes = loss '),
                        TextSpan(
                          text: '${previewLossRate * 3}%',
                          style: TextStyle(
                            color: palette.gold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            AppSizes.gapH16,
            AppFocusPrimaryButton(
              label: 'Add activity',
              loading: _saving,
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _FormFieldLabel extends StatelessWidget {
  const _FormFieldLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      color: context.palette.muted,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _LossRateField extends StatelessWidget {
  const _LossRateField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: BoxConstraints(minHeight: AppSizes.s56),
      padding: EdgeInsets.symmetric(horizontal: AppSizes.s12),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkInputFill
            : AppColors.lightInputFill,
        borderRadius: BorderRadius.circular(AppSizes.scale(11)),
        border: Border.all(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.darkInputBorder
              : AppColors.lightInputBorder,
          width: AppSizes.borderWidth,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.start,
              style: textTheme.titleLarge?.copyWith(
                color: palette.gold,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
              decoration: InputDecoration(
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                suffixText: '%',
                suffixStyle: textTheme.titleLarge?.copyWith(
                  color: palette.gold,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
              onChanged: (_) => onChanged(),
            ),
          ),
          AppSizes.gapW12,
          Text(
            AppStrings.instance.spendAddPerTenMin,
            textDirection: TextDirection.ltr,
            style: textTheme.bodySmall?.copyWith(
              color: palette.muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

OutlineInputBorder _addSpendInputBorder(
  BuildContext context, {
  bool focused = false,
  bool error = false,
}) {
  final palette = context.palette;
  final Color color;
  if (error) {
    color = palette.danger;
  } else if (focused) {
    color = palette.primary;
  } else {
    color = palette.outline;
  }

  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppSizes.scale(11)),
    borderSide: BorderSide(
      color: color,
      width: focused ? AppSizes.borderWidthStrong : AppSizes.borderWidth,
    ),
  );
}
