import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/core/services/session_service.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/features/home/presentation/widgets/level_up_overlay.dart';

class SessionResultSheet extends StatefulWidget {
  const SessionResultSheet({required this.sessionService, super.key});

  final SessionService sessionService;

  @override
  State<SessionResultSheet> createState() => _SessionResultSheetState();
}

class _SessionResultSheetState extends State<SessionResultSheet> {
  SessionCompletion? _completion;
  bool _saving = false;
  bool _completionAcknowledged = false;
  int? _selectedWeight;

  @override
  void initState() {
    super.initState();
    // Restored pending plans keep the original weight choice across relaunches.
    _selectedWeight = widget.sessionService.pendingRequestedWeight;
  }

  Future<void> _finish() async {
    final weight = _selectedWeight;
    if (_saving || weight == null) return;

    setState(() => _saving = true);
    try {
      final result = await widget.sessionService.finishActiveSession(
        weight: weight,
      );
      if (!mounted) return;
      final levelUp = result.levelUpResult;
      if (levelUp != null && levelUp.didLevelUp) {
        await LevelUpOverlay.show(context, levelUp);
      }
      if (!mounted) return;
      setState(() => _completion = result);
    } catch (error) {
      if (mounted) {
        // If the durable plan itself could not be saved, the user may choose
        // again. Once it exists, its requested weight remains immutable.
        if (!widget.sessionService.hasPendingCompletion) {
          setState(() => _selectedWeight = null);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.instance.stageThreeText('session_error')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _acknowledgeAndClose() async {
    final completion = _completion;
    if (_saving || completion == null) return;

    setState(() => _saving = true);
    try {
      // Keep the completed session and its Level Up snapshot persisted until
      // the user confirms this result. If the app closes before this point,
      // SessionRecoveryCoordinator reopens the result and replays the overlay.
      await widget.sessionService.acknowledgeCompletion();
      if (!mounted) return;
      setState(() => _completionAcknowledged = true);
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) Navigator.of(context).pop(completion);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.instance.stageThreeText('session_error')),
          ),
        );
      }
    } finally {
      if (mounted && !_completionAcknowledged) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _buildSelectionContent({
    required BuildContext context,
    required AppStrings strings,
    required String Function(String) stageThreeText,
    required AppPalette palette,
  }) {
    SessionCompletionPreview? preview;
    final selectedWeight = _selectedWeight;
    if (selectedWeight != null) {
      try {
        preview = widget.sessionService.previewActiveSession(
          weight: selectedWeight,
        );
      } catch (_) {
        // The service remains authoritative; the Save action will surface any
        // actionable failure without making the sheet itself crash.
      }
    }

    final pending = widget.sessionService.hasPendingCompletion;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          stageThreeText('session_what_done'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        AppSizes.gapH8,
        Text(
          stageThreeText('session_weight_note'),
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: palette.muted),
        ),
        AppSizes.gapH16,
        _WeightButton(
          weight: 1,
          title: strings.weightDescription(1),
          selected: selectedWeight == 1,
          enabled: !_saving && (!pending || selectedWeight == 1),
          onTap: () => _selectWeight(1),
        ),
        AppSizes.gapH8,
        _WeightButton(
          weight: 2,
          title: strings.weightDescription(2),
          selected: selectedWeight == 2,
          enabled: !_saving && (!pending || selectedWeight == 2),
          onTap: () => _selectWeight(2),
        ),
        AppSizes.gapH8,
        _WeightButton(
          weight: 3,
          title: strings.weightDescription(3),
          selected: selectedWeight == 3,
          enabled: !_saving && (!pending || selectedWeight == 3),
          onTap: () => _selectWeight(3),
        ),
        AppSizes.gapH16,
        _buildPreviewCard(
          context: context,
          stageThreeText: stageThreeText,
          preview: preview,
          palette: palette,
        ),
        if (preview?.weightWasLimited == true) ...[
          AppSizes.gapH8,
          Text(
            stageThreeText('session_weight_limit'),
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: palette.muted),
          ),
        ],
        AppSizes.gapH16,
        _SaveSessionButton(
          enabled: selectedWeight != null && !_saving,
          loading: _saving,
          label: stageThreeText('save'),
          onTap: _finish,
        ),
      ],
    );
  }

  void _selectWeight(int weight) {
    if (_saving || widget.sessionService.hasPendingCompletion) return;
    setState(() => _selectedWeight = weight);
  }

  Widget _buildPreviewCard({
    required BuildContext context,
    required String Function(String) stageThreeText,
    required SessionCompletionPreview? preview,
    required AppPalette palette,
  }) {
    return Container(
      padding: EdgeInsets.all(AppSizes.s12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        border: Border.all(color: palette.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _CompletionXpCard(
                  label: stageThreeText('skill_xp'),
                  value: preview == null
                      ? '—'
                      : AppStrings.instance.xpValue(preview.skillXp),
                ),
              ),
              AppSizes.gapW8,
              Expanded(
                child: _CompletionXpCard(
                  label: stageThreeText('session_character_points'),
                  value: preview == null
                      ? '—'
                      : AppStrings.instance.xpValue(preview.characterXp),
                ),
              ),
            ],
          ),
          AppSizes.gapH8,
          Text(
            preview == null
                ? stageThreeText('session_weight_note')
                : preview.weightWasLimited
                    ? 'Selected ×${preview.requestedWeight} · '
                        'Applied ×${preview.appliedWeight}'
                    : 'Applied ×${preview.appliedWeight} · '
                        '${preview.completedBlocks} blocks',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: palette.muted),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final stageThreeText = strings.stageThreeText;
    final completion = _completion;
    final palette = context.palette;

    return PopScope<void>(
      canPop: _completionAcknowledged,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSizes.s16,
              AppSizes.s24,
              AppSizes.s16,
              AppSizes.s24,
            ),
            child: completion == null
                ? _buildSelectionContent(
                    context: context,
                    strings: strings,
                    stageThreeText: stageThreeText,
                    palette: palette,
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: AppSizes.s48,
                          height: AppSizes.s48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: palette.gold.withValues(alpha: 0.11),
                            border: Border.all(
                              color: palette.gold.withValues(alpha: 0.30),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: AppSvgIcon(
                            AppAssets.iconCrown,
                            size: AppSizes.iconXL,
                            color: palette.gold,
                          ),
                        ),
                      ),
                      AppSizes.gapH8,
                      Text(
                        stageThreeText('session_completed'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      AppSizes.gapH16,
                      Row(
                        children: [
                          Expanded(
                            child: _CompletionXpCard(
                              label: stageThreeText('skill_xp'),
                              value: strings.xpValue(
                                completion.session.skillXp,
                              ),
                            ),
                          ),
                          AppSizes.gapW8,
                          Expanded(
                            child: _CompletionXpCard(
                              label: stageThreeText('session_character_points'),
                              value: strings.xpValue(
                                completion.session.characterXp,
                              ),
                            ),
                          ),
                        ],
                      ),
                      AppSizes.gapH12,
                      Container(
                        padding: EdgeInsets.all(AppSizes.s12),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius:
                              BorderRadius.circular(AppSizes.radiusCard),
                          border: Border.all(color: palette.outline),
                        ),
                        child: Column(
                          children: [
                            _ResultLine(
                              label: stageThreeText('session_duration'),
                              value: strings.minutesValue(
                                completion.session.activeSeconds,
                              ),
                            ),
                            _ResultLine(
                              label: stageThreeText('session_remainder'),
                              value: strings.minutesValue(
                                completion.remainderSeconds,
                              ),
                            ),
                            _ResultLine(
                              label: stageThreeText('session_weight_applied'),
                              value: '×${completion.appliedWeight}',
                            ),
                          ],
                        ),
                      ),
                      if (completion.requestedWeight > 1 &&
                          completion.appliedWeight == 1) ...[
                        AppSizes.gapH8,
                        Text(
                          stageThreeText('session_weight_limit'),
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: palette.muted),
                        ),
                      ],
                      AppSizes.gapH16,
                      _SaveSessionButton(
                        enabled: !_saving,
                        loading: _saving,
                        label: stageThreeText('save'),
                        onTap: _acknowledgeAndClose,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

}

class _WeightButton extends StatelessWidget {
  const _WeightButton({
    required this.weight,
    required this.title,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final int weight;
  final String title;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(AppSizes.scale(12));
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: AppSizes.scale(56),
          ),
          child: Ink(
            padding: EdgeInsets.symmetric(
              horizontal: AppSizes.s16,
              vertical: AppSizes.s8,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? palette.gold.withValues(alpha: 0.10)
                  : palette.surface,
              borderRadius: radius,
              border: Border.all(
                color: selected ? palette.gold : palette.outline,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: enabled ? null : palette.muted,
                      ),
                ),
              ),
              AppSizes.gapW12,
              Text(
                '×$weight',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: selected ? palette.gold : palette.muted,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SaveSessionButton extends StatelessWidget {
  const _SaveSessionButton({
    required this.enabled,
    required this.loading,
    required this.label,
    required this.onTap,
  });

  final bool enabled;
  final bool loading;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(AppSizes.scale(12));
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: radius,
        child: Ink(
          height: AppSizes.buttonHeight,
          decoration: BoxDecoration(
            gradient: enabled ? palette.goldGradient : null,
            color: enabled ? null : palette.outline,
            borderRadius: radius,
            border: Border.all(
              color: palette.goldGradient.colors.first.withValues(
                alpha: enabled ? 0.82 : 0.35,
              ),
            ),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: palette.gold.withValues(alpha: 0.16),
                      blurRadius: AppSizes.scale(12),
                      offset: Offset(0, AppSizes.scale(4)),
                    ),
                  ]
                : null,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSizes.s16,
              vertical: AppSizes.s12,
            ),
            child: Center(
              child: loading
              ? AppButtonLoadingIndicator(
                  color: palette.onPrimary,
                  size: AppSizes.scale(18),
                )
              : Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: enabled ? palette.onPrimary : palette.muted,
                        fontSize: AppSizes.scale(12),
                        fontWeight: FontWeight.w700,
                      ),
                ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompletionXpCard extends StatelessWidget {
  const _CompletionXpCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.s8,
        vertical: AppSizes.s12,
      ),
      decoration: BoxDecoration(
        color: palette.gold.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusInput),
        border: Border.all(color: palette.gold.withValues(alpha: 0.22)),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: palette.muted),
          ),
          AppSizes.gapH4,
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: palette.gold,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultLine extends StatelessWidget {
  const _ResultLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: AppSizes.s8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.palette.muted),
          ),
        ),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
      ],
    ),
  );
}
