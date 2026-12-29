import 'dart:math' as math;

import '../../core/design/kids_mode.dart';
import 'package:flutter/material.dart';

import '../../core/cloud/cloud_account.dart';
import '../../core/cloud/cloud_config.dart';
import '../../core/design/motion.dart';
import '../../core/storage/game_history.dart';
import '../../core/storage/history_scope.dart';
import '../../l10n/generated/app_localizations.dart';
import 'result_widgets.dart';
import 'game_definition.dart';

/// Result-screen comparison block: a personal-best badge, a sparkline of the
/// last ten sessions and a sentence comparing with the player's own average.
/// All comparisons use the score share (score / maximum), so they are fair
/// across difficulty tiers.
///
/// Comparisons are against the player's own history only. A percentile
/// against other people needs the server distributions and arrives with the
/// backend; nothing here is a fabricated population number.
class ResultInsights extends StatelessWidget {
  const ResultInsights({
    required this.game,
    required this.score,
    required this.maximum,
    super.key,
  });

  final GameDefinition game;
  final int score;
  final int maximum;

  @override
  Widget build(BuildContext context) {
    final store = HistoryScope.of(context);
    if (store == null || maximum <= 0) return const SizedBox.shrink();
    return FutureBuilder<List<HistoryEntry>>(
      future: store.historyForExport(game: game),
      builder: (context, snap) {
        // Kids-mode sessions stay out of bests and averages.
        final entries = snap.data
            ?.where((e) => !isKidsSession(e.game.id, e.id))
            .toList();
        if (entries == null) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _insights(context, entries),
            if (brainvolveCloudConfigured)
              if (CloudAccount.instance case final account?)
                PercentileLine(
                  account: account,
                  game: game,
                  share: score / maximum,
                ),
          ],
        );
      },
    );
  }

  /// Entries that look like the run being shown: same numbers, finished in
  /// the last fifteen minutes. They are excluded from the "usual" baseline so
  /// a personal best compares against earlier play, not against itself.
  static bool looksCurrent(
    HistoryEntry e,
    int score,
    int maximum,
    DateTime now,
  ) =>
      e.score == score &&
      e.maximum == maximum &&
      now.difference(e.completedAt.toLocal()).inMinutes.abs() <= 15;

  static bool isNewBest(
    List<HistoryEntry> entries,
    int score,
    int maximum,
    DateTime now,
  ) {
    if (maximum <= 0 || entries.isEmpty) return false;
    final share = score / maximum;
    for (final e in entries) {
      if (e.maximum <= 0) continue;
      if (looksCurrent(e, score, maximum, now)) continue;
      if (e.score / e.maximum >= share) return false;
    }
    return entries.any((e) => !looksCurrent(e, score, maximum, now));
  }

  Widget _insights(BuildContext context, List<HistoryEntry> entries) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final now = DateTime.now();
    final share = score / maximum;
    final earlier = [
      for (final e in entries)
        if (e.maximum > 0 && !looksCurrent(e, score, maximum, now)) e,
    ];
    final best = isNewBest(entries, score, maximum, now);
    final recent =
        (entries.toList()
              ..sort((a, b) => a.completedAt.compareTo(b.completedAt)))
            .reversed
            .take(10)
            .toList()
            .reversed
            .toList();
    final children = <Widget>[];
    if (best) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: _BestRibbon(label: copy.resultNewBest),
          ),
        ),
      );
    }
    if (recent.length >= 2) {
      children.add(
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            copy.resultRecentRuns,
            style: theme.textTheme.labelMedium,
          ),
        ),
      );
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: SizedBox(
            height: 34,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, e) in recent.indexed)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(
                          begin: Motion.still(context) ? 1 : 0,
                          end: 1,
                        ),
                        duration: Duration(milliseconds: 300 + 45 * i),
                        curve: Curves.easeOutBack,
                        builder: (context, grow, child) => Container(
                          height: math.max(
                            4.0,
                            (e.maximum <= 0 ? 0.0 : e.score / e.maximum) *
                                34 *
                                grow.clamp(0.0, 1.05),
                          ),
                          decoration: BoxDecoration(
                            color: e.score == score && e.maximum == maximum
                                ? theme.colorScheme.primary
                                : theme.colorScheme.primary.withValues(
                                    alpha: 0.35,
                                  ),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }
    if (earlier.length >= 3) {
      final meanShare =
          earlier.map((e) => e.score / e.maximum).reduce((a, b) => a + b) /
          earlier.length;
      final diff = meanShare > 0
          ? ((share - meanShare) / meanShare * 100)
          : 0.0;
      final pct = diff.abs().round();
      final text = pct < 5
          ? copy.resultAsUsual
          : diff > 0
          ? copy.resultAboveUsual(pct)
          : copy.resultBelowUsual(pct);
      children.add(
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (pct >= 5)
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: Motion.still(context) ? 1 : 0, end: 1),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutBack,
                  builder: (context, t, child) => Transform.translate(
                    offset: Offset(0, (diff > 0 ? 6 : -6) * (1 - t)),
                    child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
                  ),
                  child: Icon(
                    diff > 0
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 18,
                    color: diff > 0
                        ? const Color(0xff16a34a)
                        : const Color(0xffdc2626),
                  ),
                ),
              Flexible(
                child: Text(
                  text,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: pct >= 5 ? FontWeight.w700 : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (children.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// "Better than about X% of players", shown only once the server has at
/// least twenty other players of this game. Falls back to nothing offline,
/// below the sample floor or when the score beats nobody - never a fabricated
/// number.
class PercentileLine extends StatefulWidget {
  const PercentileLine({
    required this.account,
    required this.game,
    required this.share,
    super.key,
  });

  final CloudAccount account;
  final GameDefinition game;
  final double share;

  @override
  State<PercentileLine> createState() => _PercentileLineState();
}

class _PercentileLineState extends State<PercentileLine> {
  // Asked once per result, not on every rebuild of the result card.
  late final _result = widget.account.percentile(
    widget.game.id,
    'all',
    widget.share,
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<({double beats, int samples})?>(
      future: _result,
      builder: (context, snap) {
        final result = snap.data;
        final pct = ((result?.beats ?? 0) * 100).round().clamp(0, 99);
        if (result == null || result.samples < 20 || pct == 0) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              AppLocalizations.of(context).resultBeatsPlayers(pct),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A gold ribbon that drops in with a bounce and catches the light once.
class _BestRibbon extends StatelessWidget {
  const _BestRibbon({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: Motion.still(context) ? 1 : 0, end: 1),
    duration: const Duration(milliseconds: 700),
    curve: Curves.bounceOut,
    builder: (context, t, child) => Transform.translate(
      offset: Offset(0, -18 * (1 - t)),
      child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
    ),
    child: ShineSweep(
      radius: 12,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            colors: [Color(0xffffd54a), Color(0xfff59e0b)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x55f59e0b),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              size: 20,
              color: Color(0xff5c3a00),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xff5c3a00),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
