import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/features/plan/presentation/controllers/plan_controller.dart';

class AddTaskSheet extends StatefulWidget {
  const AddTaskSheet({required this.goal, super.key});
  final GoalModel goal;

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  late String _dayKey;
  late bool _canSchedule;
  bool _repeatDaily = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final today = DayKey.of(context.read<GuardedClock>().now());
    final earliestAllowed = DayKey.shift(today, EconomyConfig.minDaysAhead);
    final firstAllowed = earliestAllowed.compareTo(widget.goal.startDay) < 0
        ? widget.goal.startDay
        : earliestAllowed;
    _canSchedule = firstAllowed.compareTo(widget.goal.endDay) <= 0;
    _dayKey = _canSchedule ? firstAllowed : widget.goal.endDay;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    if (!_canSchedule) return;
    final today = DayKey.of(context.read<GuardedClock>().now());
    final earliestAllowed = DayKey.shift(today, EconomyConfig.minDaysAhead);
    final firstDate = earliestAllowed.compareTo(widget.goal.startDay) < 0
        ? widget.goal.startDay
        : earliestAllowed;
    final firstAllowedDate = DayKey.parse(firstDate);
    final lastAllowedDate = DayKey.parse(widget.goal.endDay);
    if (firstAllowedDate.isAfter(lastAllowedDate)) {
      setState(() => _canSchedule = false);
      return;
    }
    final selectedDay = DayKey.parse(_dayKey);
    final initialDate = selectedDay.isBefore(firstAllowedDate)
        ? firstAllowedDate
        : selectedDay;
    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstAllowedDate,
      lastDate: lastAllowedDate,
    );
    if (!mounted || selected == null) return;
    setState(() => _dayKey = DayKey.of(selected));
  }

  Future<void> _save() async {
    if (!_canSchedule || _saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await context.read<PlanController>().addTask(
        goalId: widget.goal.id,
        title: _titleController.text,
        dayKey: _dayKey,
        repeatDaily: _repeatDaily,
      );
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

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final palette = context.palette;
    return SafeArea(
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
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                    ),
                  ),
                ),
                AppSizes.gapH16,
                Text(
                  'DAILY ACTION',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: palette.gold,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                AppSizes.gapH4,
                Text(
                  strings.planAddTask,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                AppSizes.gapH16,
                if (!_canSchedule) ...[
                  Text(
                    strings.planNoFutureTasks,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: palette.muted),
                  ),
                  AppSizes.gapH12,
                ],
                TextFormField(
                  controller: _titleController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: strings.planTaskName),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? strings.planTaskNameRequired
                      : null,
                ),
                AppSizes.gapH12,
                InkWell(
                  onTap: _canSchedule ? _pickDate : null,
                  borderRadius: BorderRadius.circular(AppSizes.radiusInput),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: strings.planTaskDate,
                      suffixIcon: const Icon(Icons.calendar_month),
                    ),
                    child: Text(
                      DateFormat(
                        'MMM d, yyyy',
                        'en',
                      ).format(DayKey.parse(_dayKey)),
                    ),
                  ),
                ),
                AppSizes.gapH8,
                Material(
                  color: palette.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusCard),
                    side: BorderSide(color: palette.outline),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSizes.s8,
                      vertical: AppSizes.s4,
                    ),
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _repeatDaily,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        strings.planRepeatDaily,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      onChanged: _canSchedule
                          ? (value) =>
                                setState(() => _repeatDaily = value ?? false)
                          : null,
                    ),
                  ),
                ),
                AppSizes.gapH12,
                FilledButton(
                  onPressed: !_canSchedule || _saving ? null : _save,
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
                      : Text(strings.add),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
