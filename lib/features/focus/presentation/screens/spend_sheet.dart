import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/screens/focus_sheets.dart';
import 'package:life_game/features/focus/presentation/screens/add_spend_item_sheet.dart';
import 'package:life_game/features/settings/presentation/controllers/settings_controller.dart';

class SpendSheet extends StatefulWidget {
  const SpendSheet({super.key});

  @override
  State<SpendSheet> createState() => _SpendSheetState();
}

class _SpendSheetState extends State<SpendSheet> {
  static const _presets = [10, 20, 30, 60];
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
            ? AppColors.focusPanelDarkBackground
            : AppColors.focusPanelLightBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.scale(16)),
          side: BorderSide(
            color: isDark
                ? AppColors.focusPanelDarkBorder
                : AppColors.focusPanelLightBorder,
          ),
        ),
        title: Text(
          'Delete activity?',
          style: Theme.of(dialogContext).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: isDark
                ? AppColors.focusPanelDarkForeground
                : AppColors.focusPanelLightForeground,
          ),
        ),
        content: Text(
          'Remove "${item.name}" from your Spend Focus list?',
          style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
            color: palette.muted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Cancel',
              style: TextStyle(color: palette.muted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Delete',
              style: TextStyle(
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
    final palette = context.palette;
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

    final inputFill = isDark
        ? AppColors.skillTreeNodeDarkLockedBackground
        : AppColors.colorFFF7F3EC;
    final inputBorderColor = isDark
        ? AppColors.onboardingDarkInputOutline
        : AppColors.skillTreeNodeLightBorder;
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.scale(11)),
      borderSide: BorderSide(color: inputBorderColor),
    );
    final inputFocusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.scale(11)),
      borderSide: BorderSide(
        color: isDark
            ? AppColors.darkChipSelectedBorder
            : AppColors.lightChipSelectedBorder,
      ),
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
              'Spend Focus',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: AppSizes.font(18, min: 17, max: 20),
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppColors.focusPanelDarkForeground
                    : AppColors.focusPanelLightForeground,
              ),
            ),
            AppSizes.gapH16,
            const _SectionLabel(label: 'Choose an activity'),
            AppSizes.gapH8,
            if (activities.isEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: AppSizes.s8),
                child: Text(
                  'No active activities yet. Add one to start a Spend session.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: palette.muted,
                    height: 1.35,
                  ),
                ),
              ),
            Wrap(
              spacing: AppSizes.s8,
              runSpacing: AppSizes.s8,
              children: [
                ...activities.map(
                  (item) => _FocusOptionChip(
                    label:
                        '${item.name} · loss ${item.lossPer10Min}% per 10 min',
                    selected: selected?.id == item.id,
                    deleting: _deletingId == item.id,
                    onTap: () => setState(() => _selectedId = item.id),
                    onDelete: () => _deleteActivity(item),
                  ),
                ),
                _FocusOptionChip(
                  label: 'Add activity',
                  selected: false,
                  dashed: true,
                  leading: const Icon(Icons.add, size: 13),
                  onTap: _addActivity,
                ),
              ],
            ),
            AppSizes.gapH16,
            const _SectionLabel(label: 'Duration'),
            AppSizes.gapH8,
            Row(
              children: [
                for (var i = 0; i < _presets.length; i++) ...[
                  if (i > 0) SizedBox(width: AppSizes.scale(6)),
                  Expanded(
                    child: _FocusOptionChip(
                      label: '${_presets[i]} min',
                      selected:
                          !_customDuration && _selectedMinutes == _presets[i],
                      expanded: true,
                      onTap: () => setState(() {
                        _customDuration = false;
                        _selectedMinutes = _presets[i];
                      }),
                    ),
                  ),
                ],
                SizedBox(width: AppSizes.scale(6)),
                Expanded(
                  child: _FocusOptionChip(
                    label: 'Custom',
                    selected: _customDuration,
                    dashed: !_customDuration,
                    expanded: true,
                    onTap: () => setState(() => _customDuration = true),
                  ),
                ),
              ],
            ),
            if (_customDuration) ...[
              AppSizes.gapH12,
              TextField(
                controller: _customMinutesController,
                keyboardType: TextInputType.number,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isDark
                      ? AppColors.focusPanelDarkForeground
                      : AppColors.focusPanelLightForeground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
                  labelText: 'Minutes',
                  suffixText: 'min',
                  filled: true,
                  fillColor: inputFill,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: AppSizes.scale(14),
                    vertical: AppSizes.scale(12),
                  ),
                  enabledBorder: inputBorder,
                  focusedBorder: inputFocusedBorder,
                  border: inputBorder,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
            AppSizes.gapH16,
            FocusPanel(
              padding: EdgeInsets.symmetric(
                horizontal: AppSizes.s16,
                vertical: AppSizes.s16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Attention after session',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: palette.muted,
                      fontSize: AppSizes.font(12, min: 11, max: 13),
                    ),
                  ),
                  AppSizes.gapH8,
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _AttentionPreviewValue(
                          value: '${focus.displayedAttention}',
                          color: isDark
                              ? AppColors.focusPanelDarkForeground
                              : AppColors.focusPanelLightForeground,
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSizes.s10,
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: palette.muted,
                            size: AppSizes.scale(20),
                          ),
                        ),
                        _AttentionPreviewValue(
                          value: '$estimatedAfter',
                          color: loss > 0
                              ? palette.danger
                              : palette.zoneDeepFocus,
                        ),
                      ],
                    ),
                  ),
                  AppSizes.gapH6,
                  Text(
                    '$duration min × ${selected?.lossPer10Min ?? 0}% per 10 min = −$lossLabel',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: palette.muted,
                      fontSize: AppSizes.font(12, min: 11, max: 13),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            AppSizes.gapH16,
            AppFocusPrimaryButton(
              label: 'Start session',
              loading: _starting,
              onPressed: selected == null || _deletingId != null ? null : _start,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      color: context.palette.muted,
      fontSize: AppSizes.font(12, min: 11, max: 13),
      fontWeight: FontWeight.w600,
    ),
  );
}

class _FocusOptionChip extends StatelessWidget {
  const _FocusOptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
    this.onDelete,
    this.deleting = false,
    this.dashed = false,
    this.expanded = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;
  final VoidCallback? onDelete;
  final bool deleting;
  final bool dashed;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = context.palette;
    final Color background;
    final Color border;
    final Color foreground;
    if (dashed && !selected) {
      background = palette.surface.withValues(alpha: 0);
      border = isDark
          ? AppColors.darkChipSelectedBorder
          : AppColors.lightChipSelectedBorder;
      foreground = isDark
          ? AppColors.darkChipSelectedText
          : AppColors.lightChipSelectedText;
    } else if (isDark) {
      background = selected
          ? AppColors.darkChipSelectedBackground
          : AppColors.darkChipBackground;
      border = selected
          ? AppColors.darkChipSelectedBorder
          : AppColors.darkChipBorder;
      foreground = selected
          ? AppColors.darkChipSelectedText
          : AppColors.darkChipText;
    } else {
      background = selected
          ? AppColors.lightChipSelectedBackground
          : AppColors.lightChipBackground;
      border = selected
          ? AppColors.lightChipSelectedBorder
          : AppColors.lightChipBorder;
      foreground = selected
          ? AppColors.lightChipSelectedText
          : AppColors.lightChipText;
    }
    final radius = BorderRadius.circular(AppSizes.radiusPill);

    final textWidget = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: expanded ? TextAlign.center : TextAlign.start,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: foreground,
        fontSize: AppSizes.font(11, min: 10, max: 12),
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        height: 1.2,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    final chipBody = CustomPaint(
      foregroundPainter:
          dashed && !selected ? _DashedPillBorderPainter(color: border) : null,
      child: Container(
        constraints: BoxConstraints(
          minHeight: AppSizes.scale(expanded ? 38 : 36),
        ),
        padding: EdgeInsets.only(
          left: expanded ? AppSizes.scale(6) : AppSizes.scale(14),
          right: expanded
              ? AppSizes.scale(6)
              : onDelete != null
                  ? AppSizes.scale(8)
                  : AppSizes.scale(14),
          top: AppSizes.scale(8),
          bottom: AppSizes.scale(8),
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: radius,
          border: dashed && !selected ? null : Border.all(color: border),
        ),
        alignment: expanded ? Alignment.center : null,
        child: expanded
            ? FittedBox(fit: BoxFit.scaleDown, child: textWidget)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leading != null) ...[
                    IconTheme(
                      data: IconThemeData(color: foreground, size: 13),
                      child: leading!,
                    ),
                    AppSizes.gapW4,
                  ],
                  Flexible(child: textWidget),
                  if (onDelete != null) ...[
                    SizedBox(width: AppSizes.scale(6)),
                    Semantics(
                      button: true,
                      label: 'Delete $label',
                      child: InkResponse(
                        onTap: deleting ? null : onDelete,
                        radius: AppSizes.scale(14),
                        child: Padding(
                          padding: EdgeInsets.all(AppSizes.scale(2)),
                          child: deleting
                              ? SizedBox(
                                  width: AppSizes.scale(13),
                                  height: AppSizes.scale(13),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.6,
                                    color: palette.danger,
                                  ),
                                )
                              : Icon(
                                  Icons.close_rounded,
                                  size: AppSizes.scale(14),
                                  color: selected
                                      ? foreground.withValues(alpha: 0.85)
                                      : palette.muted,
                                ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: palette.surface.withValues(alpha: 0),
        borderRadius: radius,
        child: InkWell(
          onTap: deleting ? null : onTap,
          borderRadius: radius,
          child: chipBody,
        ),
      ),
    );
  }
}

class _DashedPillBorderPainter extends CustomPainter {
  const _DashedPillBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 1.0;
    const dashLength = 4.0;
    const dashGap = 3.0;
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      math.max(0, size.width - strokeWidth).toDouble(),
      math.max(0, size.height - strokeWidth).toDouble(),
    );
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dashLength, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashLength + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedPillBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _AttentionPreviewValue extends StatelessWidget {
  const _AttentionPreviewValue({required this.value, required this.color});

  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    value,
    textDirection: TextDirection.ltr,
    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
      color: color,
      fontSize: AppSizes.font(28, min: 26, max: 32),
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

SpendItemModel? _findActivity(List<SpendItemModel> items, String? id) {
  if (id != null) {
    for (final item in items) {
      if (item.id == id) return item;
    }
  }
  return items.isEmpty ? null : items.first;
}