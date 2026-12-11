import 'package:flutter/material.dart';

import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import 'daily_challenge.dart';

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
  late final DailyChallenge _challenge = DailyChallenge.forDate(widget.now());
  HistoryEntry? _best;
  var _loaded = false;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final best = await widget.store.bestChallengeResult(
        _challenge.game,
        _challenge.seed,
      );
      if (mounted) {
        setState(() {
          _best = best;
          _loaded = true;
          _failed = false;
        });
      }
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _play() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => widget.openGame(_challenge.game, seed: _challenge.seed),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final date = MaterialLocalizations.of(
      context,
    ).formatFullDate(_challenge.date);
    final game = _challenge.game;
    final best = _best;
    return Scaffold(
      appBar: AppBar(title: Text(copy.challengeTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(date, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(copy.challengeIntro),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                        Text(copy.challengeSeed(_challenge.seed)),
                        const SizedBox(height: 12),
                        Semantics(
                          container: true,
                          liveRegion: true,
                          child: Text(
                            _failed
                                ? copy.challengeUnavailable
                                : !_loaded
                                ? copy.challengeLoading
                                : best == null
                                ? copy.challengeNotPlayed
                                : copy.challengeBest(best.score, best.maximum),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _loaded ? _play : null,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    best == null ? copy.challengePlay : copy.challengeReplay,
                  ),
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
