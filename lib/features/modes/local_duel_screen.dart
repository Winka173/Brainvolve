import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/design/game_icons.dart';
import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import '../challenge/daily_challenge.dart';
import 'seeded_launch.dart';

/// Picks a free game for a same-device duel.
class LocalDuelSetupScreen extends StatelessWidget {
  const LocalDuelSetupScreen({
    super.key,
    required this.store,
    required this.openGame,
    this.now = DateTime.now,
    this.nextSeed,
  });

  final DailyChallengeStore store;
  final Widget Function(GameDefinition game, {int? seed}) openGame;
  final DateTime Function() now;
  final int Function()? nextSeed;

  static List<GameDefinition> get games => [
    for (final game in GameDefinition.values)
      if (game.access == GameAccess.free &&
          game != GameDefinition.memory &&
          game.compatibleWith(GameMode.localDuel))
        game,
  ];

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(copy.duelTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(copy.duelIntro),
                const SizedBox(height: 12),
                FutureBuilder(
                  future: store.loadModeRun(GameMode.localDuel),
                  builder: (context, snapshot) {
                    final saved = snapshot.data;
                    final game = GameDefinition.byId[saved?['game']];
                    final seed = saved?['seed'], started = saved?['startedMs'];
                    if (game == null || seed is! int || started is! int) {
                      return const SizedBox.shrink();
                    }
                    return ListTile(
                      leading: const Icon(Icons.restore_rounded),
                      title: Text(copy.duelResume(game.title(copy))),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => LocalDuelScreen(
                            store: store,
                            openGame: openGame,
                            game: game,
                            seed: seed,
                            startedAt: DateTime.fromMillisecondsSinceEpoch(
                              started,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                for (final game in games)
                  ListTile(
                    leading: Icon(game.primary.icon),
                    title: Text(game.title(copy)),
                    subtitle: Text(game.primary.label(copy)),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => LocalDuelScreen(
                          store: store,
                          openGame: openGame,
                          game: game,
                          seed:
                              nextSeed?.call() ??
                              Random().nextInt(1000000000) + 1,
                          startedAt: now(),
                        ),
                      ),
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

/// Two players take turns on the same seeded deck. The first completed
/// session with the duel's seed after it starts is Player 1's, the second
/// is Player 2's, so results come straight from saved sessions.
class LocalDuelScreen extends StatefulWidget {
  const LocalDuelScreen({
    super.key,
    required this.store,
    required this.openGame,
    required this.game,
    required this.seed,
    required this.startedAt,
  });

  final DailyChallengeStore store;
  final Widget Function(GameDefinition game, {int? seed}) openGame;
  final GameDefinition game;
  final int seed;
  final DateTime startedAt;

  @override
  State<LocalDuelScreen> createState() => _LocalDuelScreenState();
}

class _LocalDuelScreenState extends State<LocalDuelScreen> {
  List<HistoryEntry> _results = const [];
  var _loaded = false;

  @override
  void initState() {
    super.initState();
    widget.store.saveModeRun(GameMode.localDuel, {
      'game': widget.game.id,
      'seed': widget.seed,
      'startedMs': widget.startedAt.millisecondsSinceEpoch,
    });
    _load();
  }

  Future<void> _load() async {
    final results = await widget.store.seededResultsSince(
      widget.game,
      widget.seed,
      widget.startedAt,
    );
    if (results.length >= 2) {
      await widget.store.clearModeRun(GameMode.localDuel);
    }
    if (mounted) {
      setState(() {
        _results = results.take(2).toList();
        _loaded = true;
      });
    }
  }

  Future<void> _play() async {
    await openSeededGame(
      context,
      store: widget.store,
      game: widget.game,
      seed: widget.seed,
      openGame: widget.openGame,
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final turn = _results.length;
    String result(int player) => player < _results.length
        ? copy.duelScore(
            player + 1,
            _results[player].score,
            _results[player].maximum,
          )
        : copy.duelWaiting(player + 1);
    String? verdict;
    if (turn == 2) {
      final a = _results[0], b = _results[1];
      final cmp = (a.score * b.maximum).compareTo(b.score * a.maximum);
      verdict = cmp == 0 ? copy.duelTie : copy.duelWinner(cmp > 0 ? 1 : 2);
    }
    return Scaffold(
      appBar: AppBar(title: Text(copy.duelTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    container: true,
                    header: true,
                    child: Text(
                      widget.game.title(copy),
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  Text(copy.challengeSeed(widget.seed)),
                  const SizedBox(height: 12),
                  for (var player = 0; player < 2; player++)
                    Semantics(container: true, child: Text(result(player))),
                  const SizedBox(height: 12),
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Text(
                      !_loaded
                          ? copy.challengeLoading
                          : verdict ?? copy.duelTurn(turn + 1),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_loaded && turn < 2)
                    FilledButton.icon(
                      onPressed: _play,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(copy.duelPlay(turn + 1)),
                    ),
                  const SizedBox(height: 12),
                  Text(copy.duelRules, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
