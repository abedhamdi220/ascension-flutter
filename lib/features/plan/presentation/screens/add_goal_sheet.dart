import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/enums/priority_enum.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/features/plan/presentation/controllers/plan_controller.dart';

class AddGoalSheet extends StatefulWidget {
  const AddGoalSheet({this.goal, super.key});

  final GoalModel? goal;

  @override
  State<AddGoalSheet> createState() => _AddGoalSheetState();
}

class _AddGoalSheetState extends State<AddGoalSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _customCategoryController;
  late String _startDay;
  late String _endDay;
  late String _category;
  late PriorityEnum _priority;
  bool _saving = false;

  bool get _isEditing => widget.goal != null;

  @override
  void initState() {
    super.initState();
    final goal = widget.goal;
    final today = DayKey.of(context.read<GuardedClock>().now());
    _nameController = TextEditingController(text: goal?.name ?? '');
    _descriptionController = TextEditingController(
      text: goal?.description ?? '',
    );
    _customCategoryController = TextEditingController();
    _startDay = goal?.startDay ?? today;
    _endDay =
        goal?.endDay ??
        DayKey.of(DayKey.parse(today).add(const Duration(days: 30)));
    _category = goal?.category ?? 'learning';
    if (!const [
      'learning',
      'health',
      'career',
      'personal',
    ].contains(_category)) {
      _customCategoryController.text = _category;
      _category = 'custom';
    }
    _priority = goal == null
        ? PriorityEnum.medium
        : PriorityEnum.fromKey(goal.priorityKey);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _customCategoryController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool start}) async {
    final current = DayKey.parse(start ? _startDay : _endDay);
    final minimum = start ? DateTime(1) : DayKey.parse(_startDay);
    final selected = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: minimum,
      lastDate: DateTime(9999, 12, 31),
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (start) {
        _startDay = DayKey.of(selected);
        if (_endDay.compareTo(_startDay) < 0) _endDay = _startDay;
      } else {
        _endDay = DayKey.of(selected);
      }
    });
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final category = _category == 'custom'
        ? _customCategoryController.text.trim()
        : _category;
    setState(() => _saving = true);
    try {
      final controller = context.read<PlanController>();
      if (_isEditing) {
        await controller.updateGoal(
          goalId: widget.goal!.id,
          name: _nameController.text,
          description: _descriptionController.text,
          startDay: _startDay,
          endDay: _endDay,
          category: category,
          priority: _priority,
        );
      } else {
        await controller.createGoal(
          name: _nameController.text,
          description: _descriptionController.text,
          startDay: _startDay,
          endDay: _endDay,
          category: category,
          priority: _priority,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _dateLabel(String dayKey) =>
      DateFormat('MMM d, yyyy', 'en').format(DayKey.parse(dayKey));

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final palette = context.palette;

    return SafeArea(
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSizes.s16,
          AppSizes.s12,
          AppSizes.s16,
          MediaQuery.viewInsetsOf(context).bottom + AppSizes.s20,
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
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Container(
                    width: AppSizes.s40,
                    height: AppSizes.s4,
                    decoration: BoxDecoration(
                      color: palette.outline,
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                    ),
                  ),
                ),
                AppSizes.gapH12,
                Text(
                  _isEditing ? strings.planEditGoal : strings.planAddGoal,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                AppSizes.gapH12,
                TextFormField(
                  controller: _nameController,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: AppSizes.font(14, min: 13, max: 15),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: _planInputDecoration(
                    context,
                    hintText: strings.planName,
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? strings.planNameRequired
                      : null,
                ),
                AppSizes.gapH12,
                TextFormField(
                  controller: _descriptionController,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: AppSizes.font(14, min: 13, max: 15),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 2,
                  maxLines: 3,
                  decoration: _planInputDecoration(
                    context,
                    hintText: strings.planDescription,
                    alignLabelWithHint: true,
                  ),
                ),
                AppSizes.gapH12,
                LayoutBuilder(
                  builder: (context, constraints) {
                    final startField = _DateField(
                      label: strings.planStartDate,
                      value: _dateLabel(_startDay),
                      onTap: widget.goal?.isCompleted == true
                          ? null
                          : () => _pickDate(start: true),
                    );
                    final endField = _DateField(
                      label: strings.planEndDate,
                      value: _dateLabel(_endDay),
                      onTap: widget.goal?.isCompleted == true
                          ? null
                          : () => _pickDate(start: false),
                    );
                    if (constraints.maxWidth < 320) {
                      return Column(
                        children: [
                          startField,
                          AppSizes.gapH8,
                          endField,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: startField),
                        AppSizes.gapW12,
                        Expanded(child: endField),
                      ],
                    );
                  },
                ),
                AppSizes.gapH12,
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.planCategory,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: palette.muted,
                          fontSize: AppSizes.font(13, min: 12, max: 13),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _selectCategory('custom'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.symmetric(horizontal: AppSizes.s8),
                        minimumSize: const Size(48, 36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        strings.planCustomCategory,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: palette.gold,
                          fontSize: AppSizes.font(12, min: 11, max: 12),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                AppSizes.gapH8,
                Wrap(
                  spacing: AppSizes.s8,
                  runSpacing: AppSizes.s8,
                  children: [
                    _CategoryChip(
                      value: 'learning',
                      label: strings.planLearning,
                      selected: _category == 'learning',
                      onTap: _selectCategory,
                    ),
                    _CategoryChip(
                      value: 'health',
                      label: strings.planHealth,
                      selected: _category == 'health',
                      onTap: _selectCategory,
                    ),
                    _CategoryChip(
                      value: 'career',
                      label: strings.planCareer,
                      selected: _category == 'career',
                      onTap: _selectCategory,
                    ),
                    _CategoryChip(
                      value: 'personal',
                      label: strings.planPersonal,
                      selected: _category == 'personal',
                      onTap: _selectCategory,
                    ),
                  ],
                ),
                if (_category == 'custom') ...[
                  AppSizes.gapH8,
                  TextFormField(
                    controller: _customCategoryController,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: AppSizes.font(14, min: 13, max: 15),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _planInputDecoration(
                      context,
                      hintText: strings.planCustomCategory,
                    ),
                    validator: (value) =>
                        _category == 'custom' &&
                            (value == null || value.trim().isEmpty)
                        ? strings.planCustomCategory
                        : null,
                  ),
                ],
                AppSizes.gapH12,
                Text(
                  strings.planPriority,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: palette.muted,
                    fontSize: AppSizes.font(13, min: 12, max: 13),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                AppSizes.gapH8,
                Row(
                  children: [
                    Expanded(
                      child: _PriorityChip(
                        priority: PriorityEnum.low,
                        label: strings.planLow,
                        selected: _priority == PriorityEnum.low,
                        onTap: _selectPriority,
                      ),
                    ),
                    AppSizes.gapW8,
                    Expanded(
                      child: _PriorityChip(
                        priority: PriorityEnum.medium,
                        label: strings.planMedium,
                        selected: _priority == PriorityEnum.medium,
                        onTap: _selectPriority,
                      ),
                    ),
                    AppSizes.gapW8,
                    Expanded(
                      child: _PriorityChip(
                        priority: PriorityEnum.high,
                        label: strings.planHigh,
                        selected: _priority == PriorityEnum.high,
                        onTap: _selectPriority,
                      ),
                    ),
                  ],
                ),
                AppSizes.gapH16,
                _PlanSubmitButton(
                  label: _isEditing
                      ? strings.planSaveGoal
                      : strings.planCreateGoal,
                  saving: _saving,
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _selectCategory(String value) => setState(() => _category = value);
  void _selectPriority(PriorityEnum value) => setState(() => _priority = value);
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.scale(12)),
      child: InputDecorator(
        decoration: _planInputDecoration(
          context,
          labelText: label,
          suffixIcon: Icon(
            Icons.calendar_month,
            size: AppSizes.scale(18),
            color: palette.muted,
          ),
        ),
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontSize: AppSizes.font(13, min: 12, max: 14),
          ),
        ),
      ),
    );
  }
}

InputDecoration _planInputDecoration(
  BuildContext context, {
  String? hintText,
  String? labelText,
  Widget? suffixIcon,
  bool alignLabelWithHint = false,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final fill = isDark
      ? AppColors.darkInputFill
      : AppColors.focusButtonLightSecondaryBackground;
  final border = isDark
      ? AppColors.skillSessionRingTrack
      : AppColors.navigationLightBorder;
  final palette = context.palette;
  final shape = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppSizes.scale(12)),
    borderSide: BorderSide(color: border),
  );

  return InputDecoration(
    hintText: hintText,
    labelText: labelText,
    suffixIcon: suffixIcon,
    alignLabelWithHint: alignLabelWithHint,
    filled: true,
    fillColor: fill,
    isDense: true,
    contentPadding: EdgeInsets.all(AppSizes.scale(12)),
    hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: palette.muted,
      fontSize: AppSizes.font(13, min: 12, max: 14),
    ),
    labelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
      color: palette.muted,
      fontSize: AppSizes.font(11, min: 10, max: 12),
    ),
    border: shape,
    enabledBorder: shape,
    focusedBorder: shape.copyWith(
      borderSide: BorderSide(color: palette.gold, width: AppSizes.scale(1.5)),
    ),
    errorBorder: shape.copyWith(
      borderSide: BorderSide(color: Theme.of(context).colorScheme.error),
    ),
    focusedErrorBorder: shape.copyWith(
      borderSide: BorderSide(
        color: Theme.of(context).colorScheme.error,
        width: AppSizes.scale(1.5),
      ),
    ),
  );
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.value,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String value;
  final String label;
  final bool selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => _PlanEditorialChip(
    label: label,
    selected: selected,
    onTap: () => onTap(value),
  );
}

class _PriorityChip extends StatelessWidget {
  const _PriorityChip({
    required this.priority,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final PriorityEnum priority;
  final String label;
  final bool selected;
  final ValueChanged<PriorityEnum> onTap;

  @override
  Widget build(BuildContext context) => _PlanEditorialChip(
    label: label,
    selected: selected,
    expand: true,
    onTap: () => onTap(priority),
  );
}

class _PlanEditorialChip extends StatelessWidget {
  const _PlanEditorialChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.expand = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = context.palette;
    final background = isDark
        ? AppColors.darkChipBackground
        : AppColors.lightChipBackground;
    final border = selected
        ? (isDark
              ? AppColors.businessCtaDarkBorder
              : AppColors.businessCtaLightBorder)
        : (isDark ? AppColors.darkChipBorder : AppColors.lightChipBorder);
    final foreground = selected
        ? (isDark
              ? AppColors.skillSessionEndText
              : AppColors.focusButtonLightText)
        : (isDark ? AppColors.darkChipText : AppColors.lightChipText);
    final radius = BorderRadius.circular(AppSizes.radiusPill);

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? null : background,
          gradient: selected ? palette.goldGradient : null,
          borderRadius: radius,
          border: Border.all(color: border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            width: expand ? double.infinity : null,
            constraints: BoxConstraints(minHeight: AppSizes.scale(36)),
            padding: EdgeInsets.symmetric(
              horizontal: expand ? AppSizes.scale(8) : AppSizes.scale(14),
              vertical: AppSizes.scale(8),
            ),
            alignment: expand ? Alignment.center : null,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: foreground,
                fontSize: AppSizes.font(12, min: 11, max: 13),
                height: 1.1,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanSubmitButton extends StatelessWidget {
  const _PlanSubmitButton({
    required this.label,
    required this.saving,
    required this.onPressed,
  });

  final String label;
  final bool saving;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = context.palette;
    final radius = BorderRadius.circular(AppSizes.scale(12));
    final foreground = isDark
        ? AppColors.skillSessionEndText
        : AppColors.focusButtonLightText;
    final borderColor = isDark
        ? AppColors.businessCtaDarkBorder
        : AppColors.businessCtaLightBorder;

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: palette.goldGradient,
          borderRadius: radius,
          border: Border.all(color: borderColor),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: Container(
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: AppSizes.minimumInteractiveDimension,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: AppSizes.s16,
              vertical: AppSizes.scale(12),
            ),
            alignment: Alignment.center,
            child: saving
                ? AppButtonLoadingIndicator(
                    color: foreground,
                    size: AppSizes.scale(18),
                  )
                : Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: foreground,
                      fontSize: AppSizes.font(15, min: 14, max: 16),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}