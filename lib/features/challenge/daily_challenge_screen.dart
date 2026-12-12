import 'package:flutter/material.dart';

import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import 'daily_challenge.dart';
import '../modes/seeded_launch.dart';

class DailyChallengeScreen extends StatefulWidget {
  const DailyChallengeScreen({
    super.key,
    required this.store,
    required this.openGame,
    this.now = DateTime.now,
  });

  final DailyChallengeStore store;
  final Widget Function(GameDefinition game, {int? seed}) openGame;
  final DateTime Function() now;

  @override
  State<DailyChallengeScreen> createState() => _DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends State<DailyChallengeScreen> {
  late final DateTime _opened = widget.now();
  late final DailyChallenge _daily = DailyChallenge.forDate(_opened);
  late final WeeklyChallenge _weekly = WeeklyChallenge.forDate(_opened);
  HistoryEntry? _dailyBest;
  HistoryEntry? _weeklyBest;
  var _loaded = false;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final daily = await widget.store.bestChallengeResult(
        _daily.game,
        _daily.seed,
      );
      final weekly = await widget.store.bestChallengeResult(
        _weekly.game,
        _weekly.seed,
      );
      if (mounted) {
        setState(() {
          _dailyBest = daily;
          _weeklyBest = weekly;
          _loaded = true;
          _failed = false;
        });
      }
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _play(GameDefinition game, int seed) async {
    await openSeededGame(
      context,
      store: widget.store,
      game: game,
      seed: seed,
      openGame: widget.openGame,
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dates = MaterialLocalizations.of(context);
    final weekEnd = _weekly.start.add(const Duration(days: 6));
    return Scaffold(
      appBar: AppBar(title: Text(copy.challengeTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(copy.challengeIntro),
                const SizedBox(height: 16),
                _ChallengeCard(
                  heading: dates.formatFullDate(_daily.date),
                  game: _daily.game,
                  seed: _daily.seed,
                  best: _dailyBest,
                  loaded: _loaded,
                  failed: _failed,
                  notPlayed: copy.challengeNotPlayed,
                  bestLabel: copy.challengeBest,
                  play: copy.challengePlay,
                  replay: copy.challengeReplay,
                  onPlay: () => _play(_daily.game, _daily.seed),
                ),
                const SizedBox(height: 16),
                _ChallengeCard(
                  heading: copy.challengeWeek(
                    dates.formatMediumDate(_weekly.start),
                    dates.formatMediumDate(weekEnd),
                  ),
                  game: _weekly.game,
                  seed: _weekly.seed,
                  best: _weeklyBest,
                  loaded: _loaded,
                  failed: _failed,
                  notPlayed: copy.challengeWeekNotPlayed,
                  bestLabel: copy.challengeWeekBest,
                  play: copy.challengeWeekPlay,
                  replay: copy.challengeWeekReplay,
                  onPlay: () => _play(_weekly.game, _weekly.seed),
                ),
                if (_failed)
                  TextButton(
                    onPressed: _load,
                    child: Text(copy.challengeRetry),
                  ),
                const SizedBox(height: 12),
                Text(copy.challengeRules, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({
    required this.heading,
    required this.game,
    required this.seed,
    required this.best,
    required this.loaded,
    required this.failed,
    required this.notPlayed,
    required this.bestLabel,
    required this.play,
    required this.replay,
    required this.onPlay,
  });

  final String heading;
  final GameDefinition game;
  final int seed;
  final HistoryEntry? best;
  final bool loaded;
  final bool failed;
  final String notPlayed;
  final String Function(int score, int maximum) bestLabel;
  final String play;
  final String replay;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final best = this.best;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(heading, style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Semantics(
              container: true,
              header: true,
              child: Text(
                game.title(copy),
                style: theme.textTheme.headlineSmall,
              ),
            ),
            Text(game.primary.label(copy)),
            const SizedBox(height: 6),
            Text(copy.challengeSeed(seed)),
            const SizedBox(height: 12),
            Semantics(
              container: true,
              liveRegion: true,
              child: Text(
                failed
                    ? copy.challengeUnavailable
                    : !loaded
                    ? copy.challengeLoading
                    : best == null
                    ? notPlayed
                    : bestLabel(best.score, best.maximum),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: loaded ? onPlay : null,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(best == null ? play : replay),
            ),
          ],
        ),
      ),
    );
  }
}
