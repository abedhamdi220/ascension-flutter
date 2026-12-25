import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/core/widgets/skill_operation_feedback.dart';

/// Shared bottom sheet for adding a skill, sub-skill, or characteristic.
class AddSkillSheet extends StatefulWidget {
  const AddSkillSheet({
    required this.title,
    required this.onSave,
    super.key,
    this.hint,
    this.onAddCharacteristic,
  });

  final String title;
  final String? hint;
  final Future<void> Function(String name) onSave;
  final Future<void> Function()? onAddCharacteristic;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required Future<void> Function(String name) onSave,
    String? hint,
    Future<void> Function()? onAddCharacteristic,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusSheet),
        ),
      ),
      builder: (_) => AppBottomSheetSafeArea(
        child: AddSkillSheet(
          title: title,
          hint: hint,
          onSave: onSave,
          onAddCharacteristic: onAddCharacteristic,
        ),
      ),
    );
  }

  @override
  State<AddSkillSheet> createState() => _AddSkillSheetState();
}

class _AddSkillSheetState extends State<AddSkillSheet> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;

    // The sheet can be closing or its Form may not be mounted yet.
    // Treat a missing FormState as a non-submittable state instead of
    // force-unwrapping currentState.
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    setState(() => _saving = true);
    try {
      await widget.onSave(_controller.text.trim());
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        SkillOperationFeedback.show(context, error);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = (viewportHeight - bottomInset)
        .clamp(0.0, viewportHeight)
        .toDouble();

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: availableHeight * 0.85),
          child: SingleChildScrollView(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSizes.s16,
              AppSizes.s24,
              AppSizes.s16,
              AppSizes.s24,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  AppSizes.gapH16,
                  TextFormField(
                    controller: _controller,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: widget.hint ?? strings.commonEnterName,
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? strings.commonEnterName
                        : null,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  if (widget.onAddCharacteristic != null) ...[
                    AppSizes.gapH8,
                    TextButton.icon(
                      onPressed: _saving
                          ? null
                          : () async {
                              try {
                                await widget.onAddCharacteristic!.call();
                              } catch (error) {
                                if (context.mounted) {
                                  SkillOperationFeedback.show(context, error);
                                }
                              }
                            },
                      icon: AppSvgIcon(
                        AppAssets.iconPlusCircle,
                        size: AppSizes.iconM,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      label: Text(strings.professionAddCharacteristic),
                    ),
                  ],
                  AppSizes.gapH12,
                  FilledButton(
                    onPressed: _saving ? null : _submit,
                    style: _saving
                        ? FilledButton.styleFrom(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primary,
                            foregroundColor: Theme.of(context)
                                .colorScheme
                                .onPrimary,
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
                        : Text(strings.commonAdd),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
