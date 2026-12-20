import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/screens/focus_sheets.dart';

/// Non-dismissible end-of-round confirmation dialog used exclusively by the
/// Home-screen Focus games (Schulte Table and Stroop Effect).
///
/// Returns `true` when the player chooses to start another cycle, or `false`
/// when the player chooses to exit back to the previous screen.
class RecoverReplayDialog extends StatelessWidget {
  const RecoverReplayDialog({
    required this.gameName,
    required this.completedCycle,
    required this.outcome,
    super.key,
  });

  final String gameName;
  final int completedCycle;
  final FocusRecoveryOutcome outcome;

  static Future<bool> show(
    BuildContext context, {
    required String gameName,
    required int completedCycle,
    required FocusRecoveryOutcome outcome,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RecoverReplayDialog(
        gameName: gameName,
        completedCycle: completedCycle,
        outcome: outcome,
      ),
    );
    return result ?? false;
  }

  static String _formatMmSs(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final minutes = (safe ~/ 60).toString().padLeft(2, '0');
    final seconds = (safe % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final surfaceColor = isLight
        ? AppColors.focusPanelLightBackground
        : AppColors.focusPanelDarkBackground;
    final borderColor = isLight
        ? AppColors.focusPanelLightBorder
        : AppColors.focusPanelDarkBorder;

    final accLabel = _formatMmSs(outcome.accumulatedSeconds);
    final thresholdLabel = _formatMmSs(outcome.thresholdSeconds);
    final progressText = outcome.earnedReward
        ? 'Goal reached! +10% focus earned ($accLabel / $thresholdLabel).'
        : 'Focus cycle: $accLabel / $thresholdLabel toward next +10%.';

    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(horizontal: AppSizes.s24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.scale(20)),
          side: BorderSide(
            color: borderColor,
            width: AppSizes.borderWidth,
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(AppSizes.s20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: AppSizes.scale(48),
                  height: AppSizes.scale(48),
                  decoration: BoxDecoration(
                    color: p.gold.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: p.gold.withValues(alpha: 0.35),
                      width: AppSizes.borderWidth,
                    ),
                  ),
                  child: Icon(
                    Icons.replay_rounded,
                    color: p.gold,
                    size: AppSizes.scale(24),
                  ),
                ),
              ),
              AppSizes.gapH12,
              Text(
                'Round $completedCycle complete',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: p.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              AppSizes.gapH8,
              Text(
                'Do you want to play $gameName again to keep building your focus, or exit?',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: p.muted,
                  height: 1.45,
                ),
              ),
              AppSizes.gapH12,
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.s12,
                  vertical: AppSizes.s10,
                ),
                decoration: BoxDecoration(
                  color: p.gold.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppSizes.scale(12)),
                  border: Border.all(
                    color: p.gold.withValues(alpha: 0.25),
                    width: AppSizes.borderWidth,
                  ),
                ),
                child: Text(
                  progressText,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: outcome.earnedReward ? p.gold : p.onSurface,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
              AppSizes.gapH24,
              AppFocusPrimaryButton(
                label: 'Play again',
                onPressed: () => Navigator.of(context).pop(true),
              ),
              AppSizes.gapH8,
              AppFocusSecondaryButton(
                label: 'Exit',
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
