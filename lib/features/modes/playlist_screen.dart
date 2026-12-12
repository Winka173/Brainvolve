import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/design/game_icons.dart';
import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../l10n/game_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import '../challenge/daily_challenge.dart';
import 'playlist_mode.dart';
import 'seeded_launch.dart';

/// Plays a [PlaylistPlan] in order. A step is done once a session of its
/// game with its seed has been completed since the plan started, read from
/// saved sessions; the plan itself is not saved if the app closes.
class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({
    super.key,
    required this.mode,
    required this.store,
    required this.openGame,
    this.now = DateTime.now,
    this.seed,
  });

  final GameMode mode;
  final DailyChallengeStore store;
  final Widget Function(GameDefinition game, {int? seed}) openGame;
  final DateTime Function() now;
  final int? seed;

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  late DateTime _started;
  late PlaylistPlan _plan;
  final _done = <int, HistoryEntry>{};
  var _loaded = false;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  /// Resumes the saved plan for this mode, or starts and saves a new one.
  Future<void> _open({bool fresh = false}) async {
    final saved = fresh ? null : await widget.store.loadModeRun(widget.mode);
    final seed = saved?['seed'], started = saved?['startedMs'];
    if (seed is int &&
        started is int &&
        saved?['version'] == PlaylistPlan.version &&
        widget.seed == null) {
      _plan = PlaylistPlan.build(widget.mode, seed);
      _started = DateTime.fromMillisecondsSinceEpoch(started);
    } else {
      final newSeed = widget.seed ?? Random().nextInt(1000000000) + 1;
      _plan = PlaylistPlan.build(widget.mode, newSeed);
      _started = widget.now();
      await widget.store.saveModeRun(widget.mode, {
        'version': PlaylistPlan.version,
        'seed': newSeed,
        'startedMs': _started.millisecondsSinceEpoch,
      });
    }
    _done.clear();
    _ready = true;
    await _load();
  }

  Future<void> _load() async {
    for (final (i, step) in _plan.steps.indexed) {
      final results = await widget.store.seededResultsSince(
        step.game,
        step.seed,
        _started,
      );
      if (results.isNotEmpty) _done[i] = results.first;
    }
    if (_done.length == _plan.steps.length) {
      await widget.store.clearModeRun(widget.mode);
    }
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _play(int index) async {
    final step = _plan.steps[index];
    await openSeededGame(
      context,
      store: widget.store,
      game: step.game,
      seed: step.seed,
      openGame: widget.openGame,
    );
    await _load();
  }

  String _title(AppLocalizations copy) => switch (widget.mode) {
    GameMode.quickTraining => copy.quickTrainingTitle,
    GameMode.deepTraining => copy.deepTrainingTitle,
    _ => copy.marathonTitle,
  };

  String _intro(AppLocalizations copy) => switch (widget.mode) {
    GameMode.quickTraining => copy.quickTrainingIntro,
    GameMode.deepTraining => copy.deepTrainingIntro,
    _ => copy.marathonIntro,
  };

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (!_ready) {
      return Scaffold(
        appBar: AppBar(title: Text(_title(copy))),
        body: Center(child: Text(copy.challengeLoading)),
      );
    }
    final steps = _plan.steps;
    final next = [
      for (var i = 0; i < steps.length; i++)
        if (!_done.containsKey(i)) i,
    ].firstOrNull;
    final measured = [
      for (final e in _done.values)
        if (e.activeMs != null) e.activeMs!,
    ];
    final minutes = measured.fold(0, (a, b) => a + b) / 60000;
    return Scaffold(
      appBar: AppBar(title: Text(_title(copy))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_intro(copy)),
                  const SizedBox(height: 12),
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Text(
                      !_loaded
                          ? copy.challengeLoading
                          : next == null
                          ? copy.playlistDone(steps.length, minutes)
                          : copy.playlistProgress(_done.length, steps.length),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final (i, step) in steps.indexed)
                    ListTile(
                      leading: Icon(
                        _done.containsKey(i)
                            ? Icons.check_circle
                            : step.game.primary.icon,
                      ),
                      title: Text(
                        copy.playlistStep(i + 1, step.game.title(copy)),
                      ),
                      subtitle: Text(switch (_done[i]) {
                        null => step.game.primary.label(copy),
                        final r => copy.bestScore(r.score, r.maximum),
                      }),
                    ),
                  const SizedBox(height: 12),
                  if (_loaded && next != null)
                    FilledButton.icon(
                      onPressed: () => _play(next),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        copy.playlistPlay(steps[next].game.title(copy)),
                      ),
                    ),
                  if (_loaded && next != null && _done.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        setState(() => _loaded = false);
                        _open(fresh: true);
                      },
                      child: Text(copy.playlistRestart),
                    ),
                  const SizedBox(height: 12),
                  Text(copy.playlistRules, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
