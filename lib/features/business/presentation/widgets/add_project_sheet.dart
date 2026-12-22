import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/domain/business_rules.dart';
import 'package:life_game/core/enums/project_type_enum.dart';
import 'package:life_game/core/models/project_model.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/business/presentation/controllers/business_controller.dart';
import 'package:life_game/features/business/presentation/utils/business_formatters.dart';
import 'package:life_game/features/business/presentation/widgets/business_primary_button.dart';

class AddProjectSheet extends StatefulWidget {
  const AddProjectSheet({super.key, this.project});

  /// When provided, the sheet switches to edit mode for this project.
  final ProjectModel? project;

  @override
  State<AddProjectSheet> createState() => _AddProjectSheetState();
}

class _AddProjectSheetState extends State<AddProjectSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _budgetController;
  late final TextEditingController _descriptionController;
  late ProjectTypeEnum _type;
  bool _saving = false;

  bool get _isEditing => widget.project != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.project;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _budgetController = TextEditingController(
      text: existing != null
          ? BusinessFormatters.editableMoney(existing.initialBudgetCents)
          : '1000',
    );
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _type = existing?.typeOrNull ?? ProjectTypeEnum.commercial;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _budgetController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final budget = BusinessFormatters.parseCents(_budgetController.text);
    if (budget == null) {
      _showMessage('Enter a valid budget.');
      return;
    }

    setState(() => _saving = true);
    var saved = false;
    try {
      final controller = context.read<BusinessController>();
      if (_isEditing) {
        await controller.updateProject(
          projectId: widget.project!.id,
          name: _nameController.text,
          type: _type,
          initialBudgetCents: budget,
          description: _descriptionController.text,
        );
      } else {
        await controller.createProject(
          name: _nameController.text,
          type: _type,
          initialBudgetCents: budget,
          description: _descriptionController.text,
        );
      }
      if (!mounted) return;
      saved = true;
      Navigator.of(context).pop(true);
    } on BusinessRuleException catch (error) {
      _showMessage(BusinessFormatters.errorMessage(error));
    } catch (_) {
      _showMessage(AppStrings.instance.saveFailed);
    } finally {
      if (mounted && !saved) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _fieldLabel(String label, {required Color color}) {
    return Text(
      label,
      textAlign: TextAlign.start,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: color, fontSize: 13, fontWeight: FontWeight.w500),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final palette = context.palette;
    final fieldContentPadding = EdgeInsets.symmetric(
      horizontal: AppSizes.s12,
      vertical: AppSizes.s12,
    );
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.scale(11)),
      borderSide: BorderSide(color: palette.outline),
    );
    final focusedFieldBorder = fieldBorder.copyWith(
      borderSide: BorderSide(
        color: palette.primary,
        width: AppSizes.borderWidthStrong,
      ),
    );
    final errorFieldBorder = fieldBorder.copyWith(
      borderSide: BorderSide(color: palette.danger),
    );

    final sheetTitle = _isEditing
        ? strings.businessEditProject
        : strings.businessAddProject;
    final submitLabel = _isEditing
        ? strings.businessSaveProject
        : strings.businessAddProject;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSizes.s16,
            AppSizes.s8,
            AppSizes.s16,
            MediaQuery.viewInsetsOf(context).bottom + AppSizes.s16,
          ),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: AppSizes.s40,
                      height: AppSizes.s4,
                      decoration: BoxDecoration(
                        color: palette.outline,
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusPill,
                        ),
                      ),
                    ),
                  ),
                  AppSizes.gapH16,
                  Text(
                    sheetTitle,
                    textAlign: TextAlign.start,
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  AppSizes.gapH12,
                  _fieldLabel(
                    strings.businessProjectName,
                    color: palette.muted,
                  ),
                  AppSizes.gapH6,
                  TextFormField(
                    controller: _nameController,
                    enabled: !_saving,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    textAlign: TextAlign.start,
                    decoration: InputDecoration(
                      hintText: strings.businessProjectNameHint,
                      contentPadding: fieldContentPadding,
                      border: fieldBorder,
                      enabledBorder: fieldBorder,
                      focusedBorder: focusedFieldBorder,
                      errorBorder: errorFieldBorder,
                      focusedErrorBorder: errorFieldBorder,
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? strings.businessProjectNameRequired
                        : null,
                  ),
                  AppSizes.gapH12,
                  _fieldLabel(
                    strings.businessProjectType,
                    color: palette.muted,
                  ),
                  AppSizes.gapH8,
                  // The application and this English form use LTR ordering.
                  Row(
                    children: [
                      Expanded(
                        child: _ProjectTypeChip(
                          label: 'Commercial',
                          selected: _type == ProjectTypeEnum.commercial,
                          onTap: _saving
                              ? null
                              : () => setState(
                                  () => _type = ProjectTypeEnum.commercial,
                                ),
                        ),
                      ),
                      AppSizes.gapW8,
                      Expanded(
                        child: _ProjectTypeChip(
                          label: 'Personal Skill',
                          selected: _type == ProjectTypeEnum.personalSkill,
                          onTap: _saving
                              ? null
                              : () => setState(
                                  () => _type = ProjectTypeEnum.personalSkill,
                                ),
                        ),
                      ),
                    ],
                  ),
                  AppSizes.gapH12,
                  _fieldLabel(
                    strings.businessInitialBudget,
                    color: palette.muted,
                  ),
                  AppSizes.gapH6,
                  TextFormField(
                    controller: _budgetController,
                    enabled: !_saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    textInputAction: TextInputAction.next,
                    textAlign: TextAlign.start,
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                      prefixText: '\$ ',
                      contentPadding: fieldContentPadding,
                      border: fieldBorder,
                      enabledBorder: fieldBorder,
                      focusedBorder: focusedFieldBorder,
                      errorBorder: errorFieldBorder,
                      focusedErrorBorder: errorFieldBorder,
                    ),
                    validator: (value) =>
                        BusinessFormatters.parseCents(value ?? '') == null
                        ? strings.businessValidMoney
                        : null,
                  ),
                  AppSizes.gapH12,
                  _fieldLabel(
                    strings.businessProjectDescription,
                    color: palette.muted,
                  ),
                  AppSizes.gapH6,
                  TextFormField(
                    controller: _descriptionController,
                    enabled: !_saving,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    minLines: 2,
                    maxLines: 2,
                    textAlign: TextAlign.start,
                    textAlignVertical: TextAlignVertical.top,
                    decoration: InputDecoration(
                      hintText: 'Add a short project description...',
                      alignLabelWithHint: true,
                      contentPadding: fieldContentPadding,
                      border: fieldBorder,
                      enabledBorder: fieldBorder,
                      focusedBorder: focusedFieldBorder,
                      errorBorder: errorFieldBorder,
                      focusedErrorBorder: errorFieldBorder,
                    ),
                  ),
                  AppSizes.gapH16,
                  BusinessPrimaryButton(
                    label: submitLabel,
                    onPressed: _saving ? null : _save,
                    isLoading: _saving,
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

class _ProjectTypeChip extends StatelessWidget {
  const _ProjectTypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(AppSizes.radiusPill);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Ink(
            padding: EdgeInsets.symmetric(
              vertical: AppSizes.s8,
              horizontal: AppSizes.s8,
            ),
            decoration: BoxDecoration(
              color: selected ? null : palette.outline.withValues(alpha: 0.45),
              gradient: selected ? palette.goldGradient : null,
              borderRadius: radius,
              border: Border.all(
                color: Color.lerp(
                  palette.primary,
                  palette.outline,
                  selected ? 0 : 0.65,
                )!,
              ),
            ),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: selected ? palette.onPrimary : palette.onSurface,
                  fontSize: 9,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
