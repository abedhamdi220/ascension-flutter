import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/screens/focus_sheets.dart';
import 'package:life_game/features/focus/presentation/screens/recover_result_screen.dart';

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
    final messenger = ScaffoldMessenger.maybeOf(context);
    final uri = Uri.parse(url);

    try {
      await focus.startChessSession(mode: mode, url: url);
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await focus.discardChessSession();
        if (mounted) {
          messenger?.showSnackBar(
            SnackBar(content: Text('Could not open $url')),
          );
        }
      }
    } catch (error) {
      await focus.discardChessSession();
      if (!mounted) return;
      messenger?.showSnackBar(
        SnackBar(content: Text('Could not open link: $error')),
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
      messenger?.showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _discardChessSession() async {
    final focus = context.read<FocusController>();
    await focus.discardChessSession();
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
              'Recover Focus',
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
              _ActiveChessBanner(
                session: activeChess,
                onFinish: _finishChessSession,
                onDiscard: _discardChessSession,
              ),
            ],
            AppSizes.gapH12,
            Text(
              'Today: $playedToday ${playedToday == 1 ? 'reward' : 'rewards'}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: p.muted,
                fontSize: 13,
                height: 1.35,
              ),
            ),
            AppSizes.gapH8,
            _ProgressRow(
              label: 'Brain games (5 min → +10%)',
              currentSeconds: brainAccum,
              thresholdSeconds: brainThreshold,
            ),
            AppSizes.gapH8,
            _RecoverOption(
              title: 'Schulte table',
              subtitle: 'Counts toward 5 min = +10% focus',
              icon: Icons.grid_view_rounded,
              onTap: () => Navigator.of(context).pop('schulte'),
            ),
            AppSizes.gapH8,
            _RecoverOption(
              title: 'Stroop effect',
              subtitle: 'Counts toward 5 min = +10% focus',
              icon: Icons.palette_outlined,
              onTap: () => Navigator.of(context).pop('stroop'),
            ),
            AppSizes.gapH16,
            _ProgressRow(
              label: 'Chess (10 min → +10%)',
              currentSeconds: chessAccum,
              thresholdSeconds: chessThreshold,
            ),
            AppSizes.gapH8,
            _RecoverOption(
              title: 'Chess · Play (لعب)',
              subtitle: 'chess.com/play · 10 min = +10% focus',
              icon: Icons.sports_esports_outlined,
              trailingIcon: Icons.open_in_new_rounded,
              onTap: () => _openChessLink(
                mode: 'play',
                url: EconomyConfig.chessPlayUrl,
              ),
            ),
            AppSizes.gapH8,
            _RecoverOption(
              title: 'Chess · Training (تدريب)',
              subtitle: 'lichess.org/ar/study · 10 min = +10% focus',
              icon: Icons.school_outlined,
              trailingIcon: Icons.open_in_new_rounded,
              onTap: () => _openChessLink(
                mode: 'study',
                url: EconomyConfig.lichessStudyUrl,
              ),
            ),
            AppSizes.gapH12,
            Text(
              'Daily reset: focus decreases by 20% every day at 6:00 AM.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: p.muted,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveChessBanner extends StatelessWidget {
  const _ActiveChessBanner({
    required this.session,
    required this.onFinish,
    required this.onDiscard,
  });

  final ActiveChessSession session;
  final VoidCallback onFinish;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final elapsedSeconds = session.elapsedSeconds(context.read<GuardedClock>().now());
    final minutes = (elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (elapsedSeconds % 60).toString().padLeft(2, '0');

    return FocusPanel(
      padding: EdgeInsets.all(AppSizes.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.timer_outlined, color: p.gold, size: AppSizes.iconM),
              AppSizes.gapW8,
              Expanded(
                child: Text(
                  '${session.displayLabel} · $minutes:$seconds',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: p.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          AppSizes.gapH12,
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onDiscard,
                  child: const Text('Discard'),
                ),
              ),
              AppSizes.gapW8,
              Expanded(
                child: ElevatedButton(
                  onPressed: onFinish,
                  child: const Text('Finish & Log'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.label,
    required this.currentSeconds,
    required this.thresholdSeconds,
  });

  final String label;
  final int currentSeconds;
  final int thresholdSeconds;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ratio = thresholdSeconds > 0
        ? (currentSeconds / thresholdSeconds).clamp(0.0, 1.0)
        : 0.0;
    final curM = (currentSeconds ~/ 60).toString().padLeft(2, '0');
    final curS = (currentSeconds % 60).toString().padLeft(2, '0');
    final totM = (thresholdSeconds ~/ 60).toString().padLeft(2, '0');
    final totS = (thresholdSeconds % 60).toString().padLeft(2, '0');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: p.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            AppSizes.gapW8,
            Text(
              '$curM:$curS / $totM:$totS',
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: p.gold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        AppSizes.gapH4,
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: p.muted.withValues(alpha: 0.18),
            valueColor: AlwaysStoppedAnimation<Color>(p.gold),
          ),
        ),
      ],
    );
  }
}

class _RecoverOption extends StatelessWidget {
  const _RecoverOption({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.icon,
    this.trailingIcon = Icons.chevron_right,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final IconData? icon;
  final IconData trailingIcon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return FocusPanel(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.s16,
        vertical: AppSizes.s16,
      ),
      onTap: onTap,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: p.gold, size: AppSizes.iconM),
            AppSizes.gapW12,
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                  ),
                ),
                AppSizes.gapH4,
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: p.muted,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          AppSizes.gapW8,
          Icon(
            trailingIcon,
            color: p.muted,
            size: AppSizes.iconM,
          ),
        ],
      ),
    );
  }
}