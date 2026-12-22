import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/domain/age_calculator.dart';
import 'package:life_game/core/models/profile_model.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/onboarding/presentation/controllers/profile_controller.dart';
import 'package:provider/provider.dart';

class ProfileEditDialog extends StatefulWidget {
  const ProfileEditDialog({required this.profile, super.key});
  final ProfileModel? profile;

  @override
  State<ProfileEditDialog> createState() => _ProfileEditDialogState();
}

class _ProfileEditDialogState extends State<ProfileEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late DateTime _birthDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _nameController = TextEditingController(text: profile?.name ?? '');
    final savedBirthDate = profile == null
        ? null
        : AgeCalculator.tryFromDayKey(profile.birthDay);
    if (savedBirthDate != null) {
      _birthDate = savedBirthDate;
    } else {
      final now = context.read<GuardedClock>().now();
      final targetYear = now.year - 18;
      final lastDayOfMonth = DateTime(targetYear, now.month + 1, 0).day;
      _birthDate = DateTime(
        targetYear,
        now.month,
        now.day.clamp(1, lastDayOfMonth).toInt(),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final now = context.read<GuardedClock>().now();
    final date = await showDatePicker(
      context: context,
      initialDate: _birthDate,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (date != null && mounted) setState(() => _birthDate = date);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await context.read<ProfileController>().saveProfile(
        name: _nameController.text,
        birthDate: _birthDate,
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
      scrollable: true,
      title: Text(
        widget.profile == null
            ? 'Add personal information'
            : strings.editPersonalInformation,
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(labelText: strings.fullName),
              validator: (value) => value == null || value.trim().isEmpty
                  ? strings.nameRequired
                  : null,
            ),
            AppSizes.gapH12,
            AppCard(
              flat: true,
              backgroundColor: context.palette.cardBackground,
              borderColor: context.palette.cardBorder,
              radius: AppSizes.scale(16),
              onTap: _selectDate,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final formattedDate = MaterialLocalizations.of(context)
                      .formatMediumDate(_birthDate);
                  final ageLabel = strings.ageYears(
                    AgeCalculator.ageOn(
                      _birthDate,
                      context.read<GuardedClock>().now(),
                    ),
                  );
                  final compact =
                      constraints.maxWidth < 300 ||
                      MediaQuery.textScalerOf(context).scale(14) > 17.5;
                  final dateContent = Row(
                    mainAxisSize: compact ? MainAxisSize.max : MainAxisSize.min,
                    children: [
                      AppSvgIcon(AppAssets.iconCalendar, size: AppSizes.iconM),
                      AppSizes.gapW8,
                      Flexible(child: Text(formattedDate)),
                    ],
                  );

                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        dateContent,
                        AppSizes.gapH8,
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: Text(ageLabel),
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: dateContent),
                      AppSizes.gapW8,
                      Text(ageLabel),
                    ],
                  );
                },
              ),
            ),
          ],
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
