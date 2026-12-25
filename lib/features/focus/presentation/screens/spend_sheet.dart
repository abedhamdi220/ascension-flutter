import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/screens/add_spend_item_sheet.dart';
import 'package:life_game/core/widgets/app_focus_action_buttons.dart';
import 'package:life_game/features/focus/presentation/widgets/focus_panel.dart';
import 'package:life_game/features/focus/presentation/widgets/focus_shared_widgets.dart';
import 'package:life_game/features/focus/presentation/widgets/spend_sheet_widgets.dart';
import 'package:life_game/features/settings/presentation/controllers/settings_controller.dart';

class SpendSheet extends StatefulWidget {
  const SpendSheet({super.key});

  @override
  State<SpendSheet> createState() => _SpendSheetState();
}

class _SpendSheetState extends State<SpendSheet> {
  final _customMinutesController = TextEditingController(text: '45');
  String? _selectedId;
  int _selectedMinutes = 30;
  bool _customDuration = false;
  bool _starting = false;
  String? _deletingId;

  @override
  void dispose() {
    _customMinutesController.dispose();
    super.dispose();
  }

  int get _minutes {
    if (!_customDuration) return _selectedMinutes;
    return int.tryParse(_customMinutesController.text.trim()) ?? 0;
  }

  Future<void> _addActivity() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: false,
      showDragHandle: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => const AppBottomSheetSafeArea(child: AddSpendItemSheet()),
    );
    if (!mounted || result != true) return;
    final activities = context.read<FocusController>().activities;
    if (activities.isNotEmpty) {
      setState(() => _selectedId = activities.last.id);
    }
  }

  Future<void> _deleteActivity(SpendItemModel item) async {
    if (_starting || _deletingId != null) return;
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: isDark
            ? AppColors.surfacePanelDarkBackground
            : AppColors.surfacePanelLightBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusCard),
          side: BorderSide(
            color: isDark
                ? AppColors.surfacePanelDarkBorder
                : AppColors.surfacePanelLightBorder,
          ),
        ),
        title: Text(
          AppStrings.instance.spendDeleteActivityTitle,
          style: Theme.of(dialogContext).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: isDark
                ? AppColors.surfacePanelDarkForeground
                : AppColors.surfacePanelLightForeground,
          ),
        ),
        content: Text(
          AppStrings.instance.spendDeleteActivityMessage(item.name),
          style: Theme.of(dialogContext).textTheme.bodyMedium
              ?.copyWith(color: palette.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              AppStrings.instance.commonCancel,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: palette.muted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              AppStrings.instance.commonDelete,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: palette.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    setState(() => _deletingId = item.id);
    try {
      await context.read<SettingsController>().archiveActivity(item.id);
      if (!mounted) return;
      if (_selectedId == item.id) {
        setState(() => _selectedId = null);
      }
    } catch (error) {
      if (mounted) _showError(error.toString());
    } finally {
      if (mounted) setState(() => _deletingId = null);
    }
  }

  Future<void> _start() async {
    if (_starting || _deletingId != null) return;
    final focus = context.read<FocusController>();
    final activities = focus.activities;
    final selected = _findActivity(activities, _selectedId);
    if (selected == null) {
      _showError('Add or select an activity first.');
      return;
    }
    final minutes = _minutes;
    if (minutes <= 0 || minutes > 1440) {
      _showError('Enter a duration between 1 and 1440 minutes.');
      return;
    }

    setState(() => _starting = true);
    try {
      await focus.startSpend(item: selected, targetSeconds: minutes * 60);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      // Starting the session persists asynchronously. The bottom sheet may
      // be dismissed while that write is in flight, so never use its context
      // to show feedback after the State has been disposed.
      if (mounted) _showError(error.toString());
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activities = focus.activities;
    final selected = _findActivity(activities, _selectedId);
    final duration = _minutes;
    final loss = selected == null || duration <= 0
        ? 0.0
        : selected.lossPer10Min * duration / 10;
    final estimatedAfter = (focus.attention - loss)
        .clamp(EconomyConfig.minAttention, EconomyConfig.maxAttention)
        .floor();
    final lossLabel = loss.toStringAsFixed(
      loss == loss.roundToDouble() ? 0 : 1,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSizes.s16,
        AppSizes.s12,
        AppSizes.s16,
        MediaQuery.viewInsetsOf(context).bottom + AppSizes.s16,
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const FocusSheetHandle(),
            AppSizes.gapH12,
            Text(
              AppStrings.instance.homeSpendFocus,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: AppSizes.font(18, min: 17, max: 20),
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppColors.surfacePanelDarkForeground
                    : AppColors.surfacePanelLightForeground,
              ),
            ),
            AppSizes.gapH16,
            const SpendSectionLabel(label: 'Choose an activity'),
            AppSizes.gapH8,
            SpendActivitySelector(
              activities: activities,
              selectedId: selected?.id,
              deletingId: _deletingId,
              onActivitySelected: (item) =>
                  setState(() => _selectedId = item.id),
              onActivityDelete: _deleteActivity,
              onAddActivity: _addActivity,
            ),
            AppSizes.gapH16,
            const SpendSectionLabel(label: 'Duration'),
            AppSizes.gapH8,
            SpendDurationSelector(
              customDuration: _customDuration,
              selectedMinutes: _selectedMinutes,
              customMinutesController: _customMinutesController,
              onPresetSelected: (minutes) => setState(() {
                _customDuration = false;
                _selectedMinutes = minutes;
              }),
              onCustomSelected: () => setState(() => _customDuration = true),
              onCustomMinutesChanged: () => setState(() {}),
            ),
            AppSizes.gapH16,
            FocusPanel(
              padding: EdgeInsets.symmetric(
                horizontal: AppSizes.s16,
                vertical: AppSizes.s16,
              ),
              child: SpendAttentionSummary(
                currentAttention: focus.displayedAttention,
                estimatedAfter: estimatedAfter,
                durationMinutes: duration,
                lossPer10Min: selected?.lossPer10Min ?? 0,
                loss: loss,
                lossLabel: lossLabel,
              ),
            ),
            AppSizes.gapH16,
            AppFocusPrimaryButton(
              label: 'Start session',
              loading: _starting,
              onPressed: selected == null || _deletingId != null
                  ? null
                  : _start,
            ),
          ],
        ),
      ),
    );
  }
}

SpendItemModel? _findActivity(List<SpendItemModel> items, String? id) {
  if (id != null) {
    for (final item in items) {
      if (item.id == id) return item;
    }
  }
  return items.isEmpty ? null : items.first;
}
