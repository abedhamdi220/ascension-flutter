import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/attention_rules.dart';
import 'package:life_game/core/domain/focus_rules.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';

/// Four-band visual used by the V11.4 Spend-session frame. The low band
/// visually groups Popcorn and Critical; the live zone label above still uses
/// the five-zone AttentionRules model without changing any thresholds.
class SpendAttentionBar extends StatelessWidget {
  const SpendAttentionBar({required this.value, super.key});

  final double value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final attention = AttentionRules.clamp(value);

    return SizedBox(
      height: AppSizes.s20,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final marker =
          (constraints.maxWidth *
              (1 - attention / EconomyConfig.maxAttention))
              .clamp(0.0, constraints.maxWidth)
              .toDouble();

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                top: AppSizes.scale(6),
                bottom: AppSizes.scale(6),
                child: Row(
                  textDirection: TextDirection.rtl,
                  children: [
                    Expanded(
                      flex: 40,
                      child: _SpendAttentionSegment(color: palette.zonePopcorn),
                    ),
                    SizedBox(width: AppSizes.scale(3)),
                    Expanded(
                      flex: 20,
                      child: _SpendAttentionSegment(
                        color: palette.zoneFragmented,
                      ),
                    ),
                    SizedBox(width: AppSizes.scale(3)),
                    Expanded(
                      flex: 20,
                      child: _SpendAttentionSegment(
                        color: palette.zoneSustained,
                      ),
                    ),
                    SizedBox(width: AppSizes.scale(3)),
                    Expanded(
                      flex: 20,
                      child: _SpendAttentionSegment(
                        color: palette.zoneDeepFocus,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: marker - AppSizes.scale(1.5),
                top: 0,
                height: AppSizes.scale(18),
                child: Container(
                  width: AppSizes.scale(3),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.light
                        ? AppColors.focusSpendMarkerLight
                        : AppColors.focusSpendMarkerDark,
                    borderRadius: BorderRadius.circular(AppSizes.radiusBar),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

String _formatSpendDuration(int seconds) {
  final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
  final remainder = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$remainder';
}

class SpendTimerRing extends StatelessWidget {
  const SpendTimerRing({
    required this.elapsedSeconds,
    required this.targetSeconds,
    required this.ringSize,
    required this.isLightTheme,
    required this.mutedColor,
    super.key,
  });

  final ValueListenable<int> elapsedSeconds;
  final int targetSeconds;
  final double ringSize;
  final bool isLightTheme;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: elapsedSeconds,
      builder: (context, elapsed, child) {
        final isOvertime = targetSeconds > 0 && elapsed > targetSeconds;
        final displaySeconds = isOvertime
            ? (elapsed - targetSeconds)
            : math.max(0, targetSeconds - elapsed).toInt();
        final progress = targetSeconds <= 0
            ? 0.0
            : isOvertime
            ? 0.0
            : (displaySeconds / targetSeconds).clamp(0.0, 1.0).toDouble();

        return SizedBox.square(
          dimension: ringSize,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _SpendRingPainter(
                  progress: progress,
                  isLightTheme: isLightTheme,
                ),
              ),
              Center(
                child: SizedBox.square(
                  dimension: math.max(0.0, ringSize - AppSizes.s20).toDouble(),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isLightTheme
                          ? AppColors.focusSpendRingCenterLight
                          : AppColors.focusSpendRingCenterDark,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(AppSizes.s16),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isOvertime
                                    ? '+${_formatSpendDuration(displaySeconds)}'
                                    : _formatSpendDuration(displaySeconds),
                                maxLines: 1,
                                softWrap: false,
                                textDirection: TextDirection.ltr,
                                style: Theme.of(context).textTheme.headlineLarge
                                    ?.copyWith(
                                  fontSize: 44,
                                  color: isLightTheme
                                      ? AppColors
                                      .surfacePanelLightForeground
                                      : AppColors
                                      .surfacePanelDarkForeground,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                isOvertime
                                    ? 'overtime · ${_formatSpendDuration(targetSeconds)}'
                                    : 'left of ${_formatSpendDuration(targetSeconds)}',
                                maxLines: 1,
                                softWrap: false,
                                textDirection: TextDirection.ltr,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: mutedColor, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class SpendEstimatedLoss extends StatelessWidget {
  const SpendEstimatedLoss({
    required this.elapsedSeconds,
    required this.lossPer10Min,
    required this.dangerColor,
    super.key,
  });

  final ValueListenable<int> elapsedSeconds;
  final int lossPer10Min;
  final Color dangerColor;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: elapsedSeconds,
      builder: (context, elapsed, child) {
        final loss = FocusRules.spendLoss(
          lossPer10Min: lossPer10Min,
          durationSeconds: elapsed,
        );
        final lossLabel = loss.toStringAsFixed(
          loss == loss.roundToDouble() ? 0 : 1,
        );

        return Row(
          children: [
            Expanded(
              child: Text(
                'Estimated loss at finish',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            Text(
              '−$lossLabel',
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(color: dangerColor, fontWeight: FontWeight.w700),
            ),
          ],
        );
      },
    );
  }
}

class _SpendRingPainter extends CustomPainter {
  const _SpendRingPainter({required this.progress, required this.isLightTheme});

  final double progress;
  final bool isLightTheme;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 10.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;
    if (radius <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = isLightTheme
          ? AppColors.focusSpendRingTrackLight
          : AppColors.focusSpendRingTrackDark;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2, false, track);

    final boundedProgress = progress.clamp(0.0, 1.0).toDouble();
    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt
      ..color = isLightTheme
          ? AppColors.focusSpendRingProgressLight
          : AppColors.focusSpendRingProgressDark;
    if (boundedProgress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * boundedProgress,
        false,
        progressPaint,
      );
    }

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = isLightTheme
          ? AppColors.focusSpendRingBorderLight
          : AppColors.focusSpendRingBorderDark;
    canvas.drawCircle(center, (size.shortestSide - 1) / 2, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _SpendRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
          oldDelegate.isLightTheme != isLightTheme;
}

class _SpendAttentionSegment extends StatelessWidget {
  const _SpendAttentionSegment({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppSizes.scale(99)),
    child: ColoredBox(color: color),
  );
}