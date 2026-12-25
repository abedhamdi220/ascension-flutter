import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_focus_action_buttons.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/widgets/focus_panel.dart';
import 'package:life_game/features/focus/presentation/widgets/spend_session_widgets.dart';

/// Presentation-only composition for an active Spend session.
///
/// Session lifecycle, timer ownership, Eye Break coordination, persistence,
/// and navigation remain in the SpendSessionScreen route state. This widget receives an
/// immutable display snapshot and an explicit end-session callback.
class SpendSessionContent extends StatelessWidget {
  const SpendSessionContent({
    required this.session,
    required this.attention,
    required this.displayedAttention,
    required this.currentZoneLabel,
    required this.elapsedSeconds,
    required this.isLightTheme,
    required this.mutedColor,
    required this.dangerColor,
    required this.isEnding,
    required this.isEyeBreakVisible,
    required this.isBusy,
    required this.onEndSession,
    super.key,
  });

  final ActiveSpendSession session;
  final double attention;
  final int displayedAttention;
  final String currentZoneLabel;
  final ValueListenable<int> elapsedSeconds;
  final bool isLightTheme;
  final Color mutedColor;
  final Color dangerColor;
  final bool isEnding;
  final bool isEyeBreakVisible;
  final bool isBusy;
  final VoidCallback onEndSession;

  @override
  Widget build(BuildContext context) {
    return AppContentWidth(
      maxWidth: 480,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Preserve the established 220px timer ring on phone layouts,
            // shrinking only when the available content width requires it.
            final ringSize = math
                .min(
                  220.0,
                  math.max(120.0, constraints.maxWidth - AppSizes.s32),
                )
                .toDouble();

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      AppSizes.s16,
                      0,
                      AppSizes.s16,
                      AppSizes.s16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FocusPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Attention',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w500,
                                          ),
                                    ),
                                  ),
                                  Flexible(
                                    child: Text(
                                      '$currentZoneLabel Focus · $displayedAttention',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.end,
                                      textDirection: TextDirection.ltr,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: mutedColor,
                                            fontSize: 13,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              AppSizes.gapH8,
                              SpendAttentionBar(value: attention),
                            ],
                          ),
                        ),
                        AppSizes.gapH16,
                        Center(
                          child: SpendTimerRing(
                            elapsedSeconds: elapsedSeconds,
                            targetSeconds: session.targetSeconds,
                            ringSize: ringSize,
                            isLightTheme: isLightTheme,
                            mutedColor: mutedColor,
                          ),
                        ),
                        AppSizes.gapH16,
                        FocusPanel(
                          child: SpendEstimatedLoss(
                            elapsedSeconds: elapsedSeconds,
                            lossPer10Min: session.lossPer10Min,
                            dangerColor: dangerColor,
                          ),
                        ),
                        AppSizes.gapH12,
                        Text(
                          '${session.lossPer10Min}% per 10 minutes · Calculated from actual time and applied when the session ends.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(fontSize: 13, color: mutedColor),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSizes.s16,
                    AppSizes.s8,
                    AppSizes.s16,
                    AppSizes.s16,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: AppFocusPrimaryButton(
                      label: 'End session',
                      loading: isEnding,
                      onPressed: isEnding || isEyeBreakVisible || isBusy
                          ? null
                          : onEndSession,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
