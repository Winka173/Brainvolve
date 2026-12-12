import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/design/game_icons.dart';
import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import '../challenge/daily_challenge.dart';
import 'seeded_launch.dart';

/// Endless: one game, a fresh generated deck after every finished one, for
/// as long as the player wants. Only games with unbounded generation are
/// offered, so decks never repeat authored content.
class EndlessSetupScreen extends StatelessWidget {
  const EndlessSetupScreen({
    super.key,
    required this.store,
    required this.openGame,
  });

  final DailyChallengeStore store;
  final Widget Function(GameDefinition game, {int? seed}) openGame;

  static List<GameDefinition> get games => [
    for (final game in GameDefinition.values)
      if (game.access == GameAccess.free &&
          game != GameDefinition.memory &&
          game.compatibleWith(GameMode.endless))
        game,
  ];

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(copy.endlessTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(copy.endlessIntro),
                const SizedBox(height: 12),
                FutureBuilder(
                  future: store.loadModeRun(GameMode.endless),
                  builder: (context, snapshot) {
                    final saved = snapshot.data;
                    final game = GameDefinition.byId[saved?['game']];
                    final base = saved?['baseSeed'];
                    final started = saved?['startedMs'];
                    if (game == null || base is! int || started is! int) {
                      return const SizedBox.shrink();
                    }
                    return ListTile(
                      leading: const Icon(Icons.restore_rounded),
                      title: Text(copy.endlessResume(game.title(copy))),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => EndlessScreen(
                            store: store,
                            openGame: openGame,
                            game: game,
                            baseSeed: base,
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
                        builder: (_) => EndlessScreen(
                          store: store,
                          openGame: openGame,
                          game: game,
                          baseSeed: Random().nextInt(900000000) + 1,
                          startedAt: DateTime.now(),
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

class EndlessScreen extends StatefulWidget {
  const EndlessScreen({
    super.key,
    required this.store,
    required this.openGame,
    required this.game,
    required this.baseSeed,
    required this.startedAt,
  });

  final DailyChallengeStore store;
  final Widget Function(GameDefinition game, {int? seed}) openGame;
  final GameDefinition game;

  /// Deck n of the run uses seed baseSeed + n.
  final int baseSeed;
  final DateTime startedAt;

  @override
  State<EndlessScreen> createState() => _EndlessScreenState();
}

class _EndlessScreenState extends State<EndlessScreen> {
  final _results = <HistoryEntry>[];
  var _loaded = false;

  @override
  void initState() {
    super.initState();
    widget.store.saveModeRun(GameMode.endless, {
      'game': widget.game.id,
      'baseSeed': widget.baseSeed,
      'startedMs': widget.startedAt.millisecondsSinceEpoch,
    });
    _load();
  }

  /// Counts finished decks in order; the run stops at the first unfinished.
  Future<void> _load() async {
    while (true) {
      final found = await widget.store.seededResultsSince(
        widget.game,
        widget.baseSeed + _results.length,
        widget.startedAt,
      );
      if (found.isEmpty) break;
      _results.add(found.first);
    }
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _play() async {
    await openSeededGame(
      context,
      store: widget.store,
      game: widget.game,
      seed: widget.baseSeed + _results.length,
      openGame: widget.openGame,
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final done = _results.length;
    final average = done == 0
        ? 0
        : (100 *
                  _results.fold(0.0, (sum, r) => sum + r.score / r.maximum) /
                  done)
              .round();
    return Scaffold(
      appBar: AppBar(title: Text(copy.endlessTitle)),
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
                  const SizedBox(height: 12),
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Text(
                      !_loaded
                          ? copy.challengeLoading
                          : done == 0
                          ? copy.endlessStart
                          : copy.endlessProgress(done, average),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_loaded)
                    FilledButton.icon(
                      onPressed: _play,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(copy.endlessPlay(done + 1)),
                    ),
                  const SizedBox(height: 12),
                  Text(copy.endlessRules, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
