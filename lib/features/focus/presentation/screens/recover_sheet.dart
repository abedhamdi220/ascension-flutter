import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/widgets/focus_shared_widgets.dart';
import 'package:life_game/features/focus/presentation/screens/recover_result_screen.dart';
import 'package:life_game/features/focus/presentation/widgets/recover_sheet_widgets.dart';

class RecoverSheet extends StatefulWidget {
  const RecoverSheet({super.key});

  @override
  State<RecoverSheet> createState() => _RecoverSheetState();
}

class _RecoverSheetState extends State<RecoverSheet> {
  Timer? _chessTicker;

  @override
  void initState() {
    super.initState();
    _chessTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (context.read<FocusController>().activeChessSession != null) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _chessTicker?.cancel();
    _chessTicker = null;
    super.dispose();
  }

  Future<void> _openChessLink({
    required String mode,
    required String url,
  }) async {
    final focus = context.read<FocusController>();
    if (focus.activeChessSession != null || focus.isBusy) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final uri = Uri.parse(url);
    String? startedSessionId;

    try {
      final session = await focus.startChessSession(mode: mode, url: url);
      startedSessionId = session.id;
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await focus.discardChessSession(expectedSessionId: startedSessionId);
        if (mounted) {
          messenger?.showSnackBar(
            SnackBar(
              content: Text(AppStrings.instance.recoverCouldNotOpenUrl(url)),
            ),
          );
        }
      }
    } catch (error) {
      if (startedSessionId != null) {
        await focus.discardChessSession(expectedSessionId: startedSessionId);
      }
      if (!mounted) return;
      messenger?.showSnackBar(
        SnackBar(
          content: Text(AppStrings.instance.recoverCouldNotOpenLink(error)),
        ),
      );
    }
  }

  Future<void> _finishChessSession() async {
    final focus = context.read<FocusController>();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final session = focus.activeChessSession;
    if (session == null) return;

    try {
      final outcome = await focus.finishChessSession();
      if (!mounted) return;
      await RecoverResultScreen.openOutcome(
        context,
        gameName: session.displayLabel,
        outcome: outcome,
        primaryMetricLabel: 'DURATION',
        primaryMetricValue: _formatMmSs(outcome.addedSeconds),
        secondaryMetricLabel: 'Progress',
        secondaryMetricValue:
            '${_formatMmSs(outcome.accumulatedSeconds)} / '
            '${_formatMmSs(outcome.thresholdSeconds)}',
      );
    } catch (error) {
      if (!mounted) return;
      messenger?.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _discardChessSession() async {
    final focus = context.read<FocusController>();
    final sessionId = focus.activeChessSession?.id;
    await focus.discardChessSession(expectedSessionId: sessionId);
  }

  static String _formatMmSs(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final minutes = (safe ~/ 60).toString().padLeft(2, '0');
    final seconds = (safe % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusController>();
    final p = context.palette;
    final playedToday = focus.recoverGamesToday;
    final activeChess = focus.activeChessSession;

    final brainAccum = focus.brainGameAccumulatedSeconds;
    final brainThreshold = EconomyConfig.brainGameThresholdSeconds;
    final chessAccum = focus.chessAccumulatedSeconds;
    final chessThreshold = EconomyConfig.chessThresholdSeconds;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSizes.s16,
        AppSizes.s12,
        AppSizes.s16,
        AppSizes.s32,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FocusSheetHandle(),
            AppSizes.gapH12,
            Text(
              AppStrings.instance.homeRecoverFocus,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            AppSizes.gapH12,
            const FocusHeroBanner(
              eyebrow: 'FOCUS TRAINING',
              title: 'Train attention & clarity',
              subtitle: 'Schulte · Stroop · Chess Play · Lichess Study',
              height: 116,
              editorial: true,
            ),
            if (activeChess != null) ...[
              AppSizes.gapH12,
              ActiveChessBanner(
                displayLabel: activeChess.displayLabel,
                elapsedSeconds: activeChess.elapsedSeconds(
                  context.read<GuardedClock>().now(),
                ),
                onFinish: _finishChessSession,
                onDiscard: _discardChessSession,
              ),
            ],
            AppSizes.gapH12,
            Text(
              AppStrings.instance.recoverTodayRewards(playedToday),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: p.muted, fontSize: 13, height: 1.35),
            ),
            AppSizes.gapH8,
            RecoverProgressRow(
              label: 'Brain games (5 min → +10%)',
              currentSeconds: brainAccum,
              thresholdSeconds: brainThreshold,
            ),
            AppSizes.gapH8,
            RecoverOptionTile(
              title: 'Schulte table',
              subtitle: 'Counts toward 5 min = +10% focus',
              icon: Icons.grid_view_rounded,
              onTap: () => Navigator.of(context).pop('schulte'),
            ),
            AppSizes.gapH8,
            RecoverOptionTile(
              title: 'Stroop effect',
              subtitle: 'Counts toward 5 min = +10% focus',
              icon: Icons.palette_outlined,
              onTap: () => Navigator.of(context).pop('stroop'),
            ),
            AppSizes.gapH16,
            RecoverProgressRow(
              label: 'Chess (10 min → +10%)',
              currentSeconds: chessAccum,
              thresholdSeconds: chessThreshold,
            ),
            AppSizes.gapH8,
            IgnorePointer(
              ignoring: activeChess != null,
              child: Opacity(
                opacity: activeChess != null ? 0.5 : 1.0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RecoverOptionTile(
                      title: 'Chess · Play',
                      subtitle: 'chess.com/play · 10 min = +10% focus',
                      icon: Icons.sports_esports_outlined,
                      trailingIcon: Icons.open_in_new_rounded,
                      onTap: () => _openChessLink(
                        mode: 'play',
                        url: EconomyConfig.chessPlayUrl,
                      ),
                    ),
                    AppSizes.gapH8,
                    RecoverOptionTile(
                      title: 'Chess · Training',
                      subtitle: 'lichess.org/study · 10 min = +10% focus',
                      icon: Icons.school_outlined,
                      trailingIcon: Icons.open_in_new_rounded,
                      onTap: () => _openChessLink(
                        mode: 'study',
                        url: EconomyConfig.lichessStudyUrl,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AppSizes.gapH12,
            Text(
              AppStrings.instance.recoverDailyResetNotice,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: p.muted, fontSize: 12, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}
