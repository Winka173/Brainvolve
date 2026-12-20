import 'dart:math' as math;

import '../../core/design/skill_palette.dart';
import '../framework/board_kit.dart';
import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_pause_panel.dart';
import '../framework/session_storage_notice.dart';
import '../framework/session_storage_state.dart';
import '../framework/session_score_card.dart';
import '../framework/session_start_actions.dart';
import '../framework/puzzle_level_ui.dart';
import '../framework/puzzle_levels.dart';
import '../framework/game_definition.dart';
import '../framework/result_insights.dart';
import '../framework/tier_picker.dart';
import 'water_sort_rules.dart';
import 'water_sort_session.dart';
import 'water_sort_tube.dart';
import '../../core/design/finite_motion.dart';
import '../../core/audio/haptics.dart';
import '../../core/design/motion.dart';

enum _Stage { setup, puzzle, paused, result }

enum _Notice { source, empty, blocked, moved, undo }

class WaterSortScreen extends StatefulWidget {
  const WaterSortScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.elapsedMilliseconds,
    this.levelStore,
  });

  final int initialSeed;
  final WaterSessionStore store;
  final int Function()? elapsedMilliseconds;
  final PuzzleLevelStore? levelStore;

  @override
  State<WaterSortScreen> createState() => _WaterSortScreenState();
}

class _WaterSortScreenState
    extends SessionStorageState<WaterSortScreen, WaterSessionConflict> {
  late int _seed = widget.initialSeed;
  late final AppLifecycleListener _lifecycle;
  late final _trainingTime = ActiveTrainingClock(
    elapsedMilliseconds: widget.elapsedMilliseconds,
  );
  WaterTier _tier = WaterTier.starter;
  bool _levelMode = false;
  int _level = 1;
  Set<int> _completedLevels = {};
  Map<int, int> _levelStars = {};
  bool _levelsLoaded = false;
  bool _levelRecorded = false;
  _Stage _stage = _Stage.setup;
  WaterRun? _run;
  int? _selected;
  ({int from, int to})? _pour;
  final _tubeKeys = <int, GlobalKey>{};
  var _pourTick = 0;
  _Notice? _notice;
  int _transferred = 0;
  bool _practice = false;
  bool _confirming = false;
  bool _temporary = false;
  bool _restored = false;
  WaterSession? _session;
  WaterSession? _lastResult;
  ({WaterAction action, int? activeMs})? _pending;

  bool get _atLimit => !(_session?.hasRoom ?? true);

  bool get _inProgress => _stage == _Stage.puzzle || _stage == _Stage.paused;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _pause, onHide: _pause);
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _trainingTime.stop();
    super.dispose();
  }

  Future<void> _load() => storeSession(() async {
    _trainingTime.restore(null);
    final active = await widget.store.activeWater();
    final latest = await widget.store.latestWaterResult();
    if (!mounted) return;
    setState(() {
      _session = null;
      _pending = null;
      _lastResult = latest;
      _temporary = false;
      if (active == null) {
        _stage = _Stage.setup;
      } else {
        _apply(active);
        _restored = true;
        _stage = _Stage.paused;
      }
    });
  }, opening: true);

  @override
  void onStorageUnavailable() {
    _session = null;
    _pending = null;
    _stage = _Stage.setup;
  }

  Future<void> _loadLevels() async {
    final store = widget.levelStore;
    if (store == null || _levelsLoaded) return;
    final done = await store.loadPuzzleLevels(WaterPuzzle.gameId);
    final stars = await store.loadLevelStars(WaterPuzzle.gameId);
    if (!mounted) return;
    setState(() {
      _completedLevels = done;
      _levelStars = stars;
      _levelsLoaded = true;
    });
  }

  void _recordLevel() {
    if (!_levelMode || _practice || _levelRecorded) return;
    final store = widget.levelStore;
    if (store == null) return;
    _levelRecorded = true;
    _completedLevels = {..._completedLevels, _level};
    final stars = ResultStars.earned(_run?.points ?? 0);
    if (stars > (_levelStars[_level] ?? 0)) {
      _levelStars = {..._levelStars, _level: stars};
    }
    store.completePuzzleLevel(WaterPuzzle.gameId, _level, stars: stars);
  }

  void _apply(WaterSession session) {
    _session = session;
    _trainingTime.restore(session.activeMs);
    _seed = session.seed;
    _tier = session.tier;
    _run = session.replay();
    _practice = false;
    _selected = null;
    _notice = null;
    if (session.completedMs != null) _lastResult = session;
  }

  Future<void> _start({bool practice = false, bool freshSeed = false}) async {
    if (_levelMode && !practice) {
      _tier =
          WaterTier.values[puzzleTierIndex(_level, WaterTier.values.length)];
      _seed = rampedPuzzleSeed(
        _level,
        WaterTier.values.length,
        (seed, tier) => WaterPuzzle.generate(
          seed: seed,
          tier: WaterTier.values[tier],
        ).solution.length.toDouble(),
      );
    }
    final seed = freshSeed && !_levelMode
        ? (_seed - 1 + 104729) % WaterPuzzle.maxSeed + 1
        : _seed;
    if (practice || _temporary) {
      _trainingTime.restore(null);
      final puzzle = WaterPuzzle.generate(
        seed: practice ? 12 : seed,
        tier: practice ? WaterTier.starter : _tier,
      );
      setState(() {
        _session = null;
        _seed = seed;
        _run = WaterRun(puzzle);
        _practice = practice;
        _selected = null;
        _notice = null;
        _restored = false;
        _stage = _Stage.puzzle;
      });
      return;
    }
    await storeSession(() async {
      final session = await widget.store.startWater(
        seed: seed,
        tier: _tier,
        measureActiveTime: true,
      );
      if (!mounted) return;
      setState(() {
        final restored =
            session.revision > 0 ||
            session.seed != seed ||
            session.tier != _tier ||
            WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed;
        _apply(session);
        _restored = restored;
        _stage = restored ? _Stage.paused : _Stage.puzzle;
        _startPuzzleTime();
      });
    });
  }

  void _startPuzzleTime() {
    if (_stage == _Stage.puzzle && !_run!.board.solved && !_atLimit) {
      _trainingTime.start();
    }
  }

  void _pick(int tube) {
    final run = _run!;
    final source = _selected;
    if (_stage != _Stage.puzzle ||
        run.board.solved ||
        storageLocked ||
        _pending != null ||
        _atLimit) {
      return;
    }
    if (source != null && source != tube) {
      final move = (from: source, to: tube);
      _transferred = run.board.pourAmount(move);
      if (_transferred == 0) {
        setState(() => _notice = _Notice.blocked);
        FeedbackAudio.outcome(context, correct: false);
      } else {
        setState(() {
          _pour = move;
          _pourTick++;
        });
        _act(WaterAction.pour(move));
      }
      return;
    }
    setState(() {
      if (source == null) {
        if (run.board.tubes[tube].isEmpty) {
          _notice = _Notice.empty;
        } else {
          _selected = tube;
          _notice = _Notice.source;
        }
      } else {
        _selected = null;
        _notice = null;
      }
    });
  }

  void _act(WaterAction action) {
    if (storageLocked || _pending != null) return;
    if (_session == null) {
      setState(() {
        switch (action) {
          case WaterPour(:final move):
            _run!.pour(move);
          case WaterUndo():
            _run!.undo();
          case WaterRestart():
            _run = WaterRun(_run!.puzzle);
        }
        _setMoveFeedback(action);
      });
      _playSolved(action);
    } else {
      _pending = (action: action, activeMs: _trainingTime.stop());
      _save();
    }
  }

  Future<void> _save() => storeSession(() async {
    final pending = _pending!;
    final action = pending.action;
    final saved = await widget.store.saveWater(
      _session!,
      action,
      activeMs: pending.activeMs,
    );
    if (!mounted) return;
    setState(() {
      _pending = null;
      _apply(saved);
      _setMoveFeedback(action);
      _startPuzzleTime();
    });
    _playSolved(action);
  });

  void _playSolved(WaterAction action) {
    if (action is WaterPour && _stage == _Stage.puzzle && _run!.board.solved) {
      FeedbackAudio.play(context, FeedbackCue.complete);
      _recordLevel();
    }
  }

  void _setMoveFeedback(WaterAction action) {
    _selected = null;
    _notice = switch (action) {
      WaterPour() => _Notice.moved,
      WaterUndo() => _Notice.undo,
      WaterRestart() => null,
    };
  }

  void _undo() {
    if (_run!.canUndo && !_atLimit) _act(const WaterAction.undo());
  }

  Future<void> _restart(AppLocalizations copy) async {
    if (_run!.moves > 0) {
      _trainingTime.stop();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(copy.waterRestart),
          content: Text(copy.waterRestartHelp),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(copy.waterRestart),
            ),
          ],
        ),
      );
      if (!mounted || _stage != _Stage.puzzle) return;
      if (confirmed != true) {
        _startPuzzleTime();
        return;
      }
    }
    _act(const WaterAction.restart());
  }

  Future<void> _pause() async {
    if (_stage != _Stage.puzzle) return;
    final activeMs = _trainingTime.stop();
    setState(() => _stage = _Stage.paused);
    final session = _session;
    if (session == null ||
        session.completedMs != null ||
        activeMs == null ||
        activeMs == session.activeMs ||
        storageLocked ||
        _pending != null) {
      return;
    }
    await storeSession(() async {
      final saved = await widget.store.saveWaterActiveTime(session, activeMs);
      if (mounted) _session = saved;
    }, retainForRetry: true);
  }

  void _resume() {
    if (storageLocked ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    setState(() {
      _stage = _Stage.puzzle;
      _restored = false;
      _startPuzzleTime();
    });
  }

  Future<void> _leave(AppLocalizations copy) async {
    if (!_inProgress || _confirming || storageBusy) return;
    _confirming = true;
    final alreadyPaused = _stage == _Stage.paused;
    await _pause();
    if (!mounted) return;
    if (_session != null) {
      _confirming = false;
      if (saveStatus == null) Navigator.pop(context);
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(copy.quitTitle),
        content: Text(copy.quitBody),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, false),
            child: Text(copy.keepPlaying),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(copy.quit),
          ),
        ],
      ),
    );
    if (!mounted) return;
    _confirming = false;
    if (leave == true) {
      Navigator.pop(context);
    } else if (!alreadyPaused &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _resume();
    }
  }

  Future<void> _discard(AppLocalizations copy) async {
    final session = _session;
    if (session == null || storageLocked) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(copy.discardTitle),
        content: Text(copy.quitBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(copy.discardSession),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await storeSession(() async {
      await widget.store.discardWater(session);
      if (!mounted) return;
      setState(() {
        _session = null;
        _trainingTime.restore(null);
        _pending = null;
        _stage = _Stage.setup;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return PopScope<void>(
      canPop:
          !storageLocked &&
          (!_inProgress ||
              (_session != null &&
                  (_stage == _Stage.paused || _session!.activeMs == null))),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(copy);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(copy.waterTitle),
          actions: [
            if (_stage == _Stage.puzzle)
              IconButton(
                tooltip: copy.pause,
                onPressed: _pause,
                icon: const Icon(Icons.pause_rounded),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 722),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (saveStatus case final status?)
                      _saveNotice(copy, status),
                    if (storageBusy && _stage == _Stage.setup)
                      Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: copy.loadingSession,
                        ),
                      )
                    else
                      switch (_stage) {
                        _Stage.setup => _setup(copy),
                        _Stage.puzzle => BoardSkin(
                          feel: true,
                          skill: GameSkillScope.maybeOf(context),
                          child: _puzzle(copy),
                        ),
                        _Stage.paused => _paused(copy),
                        _Stage.result => _result(copy),
                      },
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _saveNotice(AppLocalizations copy, SessionSaveStatus status) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SessionStorageNotice(
          status: status,
          busy: storageBusy,
          reload: _load,
          retry: _pending != null ? _save : retryStoredSession,
        ),
      );

  Widget _setup(AppLocalizations copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.tertiaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(
                child: Icon(Icons.water_drop_outlined, size: 38),
              ),
              const SizedBox(height: 8),
              Text(
                copy.waterIntro,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onTertiaryContainer,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (widget.levelStore != null) ...[
          Builder(
            builder: (context) {
              _loadLevels();
              return const SizedBox.shrink();
            },
          ),
          PuzzleModePicker(
            levelMode: _levelMode,
            level: _level,
            doneCount: _completedLevels.length,
            openLevel: highestOpenLevel(_completedLevels),
            done: _completedLevels,
            stars: _levelStars,
            locked: storageLocked,
            onModeChanged: (mode) => setState(() => _levelMode = mode),
            onLevelChanged: (level) => setState(() => _level = level),
          ),
          const SizedBox(height: 10),
        ],
        if (!_levelMode) ...[
          TierPicker(
            values: WaterTier.values,
            selected: _tier,
            locked: storageLocked,
            onSelected: (tier) => setState(() => _tier = tier),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          copy.waterDifficulty(
            _levelMode
                ? WaterTier
                      .values[puzzleTierIndex(_level, WaterTier.values.length)]
                      .colors
                : _tier.colors,
            _levelMode
                ? WaterTier
                      .values[puzzleTierIndex(_level, WaterTier.values.length)]
                      .capacity
                : _tier.capacity,
          ),
        ),
        const SizedBox(height: 14),
        SessionStartActions(
          locked: storageLocked,
          temporary: saveStatus == SessionSaveStatus.unavailable || _temporary,
          onStart: _start,
          onTemporary: () {
            _temporary = true;
            clearStorageNotice();
            _start();
          },
          onTutorial: () => _start(practice: true),
          onLastResult: switch (_lastResult) {
            final result? => () => setState(() {
              _apply(result);
              _stage = _Stage.result;
            }),
            null => null,
          },
          startLabel: copy.logicStart,
        ),
      ],
    );
  }

  Widget _puzzle(AppLocalizations copy) {
    final theme = Theme.of(context);
    final run = _run!;
    final board = run.board;
    final solved = board.solved;
    final notice = _notice;
    final message = solved
        ? copy.waterSolved
        : _atLimit
        ? copy.waterHistoryLimit
        : switch (notice) {
            _Notice.source => copy.waterFrom(_selected! + 1),
            _Notice.empty => copy.waterEmptySource,
            _Notice.blocked => copy.waterBlocked,
            _Notice.moved => copy.waterPoured(_transferred),
            _Notice.undo => copy.waterUndone,
            null => copy.waterChooseSource,
          };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          alignment: WrapAlignment.spaceBetween,
          children: [
            if (_practice)
              Text(copy.practice, style: theme.textTheme.labelLarge),
            if (_levelMode && !_practice)
              Text(copy.puzzleLevel(_level), style: theme.textTheme.labelLarge),
            Text(copy.waterMoves(run.moves), style: theme.textTheme.labelLarge),
            if (!_practice)
              Text(
                copy.parOnly(run.puzzle.solution.length),
                style: theme.textTheme.labelLarge,
              ),
          ],
        ),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            copy.ruleWaterSort,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ),
        if (!_practice) ...[
          const SizedBox(height: 6),
          Semantics(
            label: copy.puzzleSortedPercent((board.progress * 100).round()),
            excludeSemantics: true,
            child: Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: board.progress),
                      duration: const Duration(milliseconds: 300),
                      builder: (context, value, _) =>
                          LinearProgressIndicator(value: value, minHeight: 6),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  copy.puzzleSortedPercent((board.progress * 100).round()),
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            final available = (constraints.maxWidth / 86).floor().clamp(
              2,
              board.tubes.length,
            );
            final columns = available >= board.tubes.length
                ? available
                : (board.tubes.length / (board.tubes.length / available).ceil())
                      .ceil();
            final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
            return Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 9,
              children: [
                for (final (index, tube) in board.tubes.indexed)
                  _PourTilt(
                    key: _tubeKeys.putIfAbsent(index, GlobalKey.new),
                    tick: _pour?.from == index ? _pourTick : null,
                    toRight: (_pour?.to ?? 0) > index,
                    target: _pour?.from == index ? _tubeKeys[_pour!.to] : null,
                    color:
                        _pour?.from == index &&
                            board.tubes[_pour!.to].isNotEmpty
                        ? WaterTube.pigment(board.tubes[_pour!.to].last)
                        : null,
                    child: SizedBox(
                      width: width,
                      // Drag one tube onto another to pour; taps still work.
                      child: DragTarget<int>(
                        onWillAcceptWithDetails: (d) {
                          if (d.data == index) return false;
                          Haptics.selection();
                          return true;
                        },
                        onAcceptWithDetails: (d) {
                          if (_selected != d.data) {
                            _selected = null;
                            _pick(d.data);
                          }
                          _pick(index);
                        },
                        builder: (context, hovering, _) => Draggable<int>(
                          data: index,
                          maxSimultaneousDrags:
                              solved ||
                                  storageLocked ||
                                  _pending != null ||
                                  _atLimit ||
                                  tube.isEmpty
                              ? 0
                              : 1,
                          feedback: LiftedDrag(
                            child: SizedBox(
                              width: width,
                              child: WaterTube(
                                index: index,
                                volume: tube,
                                capacity: board.capacity,
                                selected: true,
                                onPress: null,
                              ),
                            ),
                          ),
                          childWhenDragging: Opacity(
                            opacity: .35,
                            child: WaterTube(
                              index: index,
                              volume: tube,
                              capacity: board.capacity,
                              selected: false,
                              onPress: null,
                            ),
                          ),
                          child: WaterTube(
                            key: ValueKey('water-tube-$index'),
                            index: index,
                            volume: tube,
                            capacity: board.capacity,
                            selected: _selected == index || hovering.isNotEmpty,
                            onPress:
                                solved ||
                                    storageLocked ||
                                    _pending != null ||
                                    _atLimit
                                ? null
                                : () => _pick(index),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: Text(message, style: theme.textTheme.titleMedium),
        ),
        const SizedBox(height: 10),
        if (solved)
          FilledButton(
            onPressed: () => setState(
              () => _stage = _practice ? _Stage.setup : _Stage.result,
            ),
            child: Text(_practice ? copy.practiceDone : copy.viewResults),
          )
        else ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              OutlinedButton(
                onPressed:
                    run.canUndo &&
                        !storageLocked &&
                        _pending == null &&
                        !_atLimit
                    ? _undo
                    : null,
                child: Text(copy.waterUndo, textAlign: TextAlign.center),
              ),
              TextButton(
                onPressed: storageLocked || _pending != null
                    ? null
                    : _practice
                    ? () => setState(() => _stage = _Stage.setup)
                    : () => _restart(copy),
                child: Text(_practice ? copy.practiceDone : copy.waterRestart),
              ),
            ],
          ),
          if (_practice) ...[
            const SizedBox(height: 6),
            Text(copy.waterPracticeHelp),
          ],
        ],
      ],
    );
  }

  Widget _paused(AppLocalizations copy) => SessionPausePanel(
    message: _restored ? copy.waterRestored(_run!.moves) : copy.pauseHelp,
    locked: storageLocked,
    onResume: _resume,
    onDiscard: _session != null && _session!.completedMs == null
        ? () => _discard(copy)
        : null,
  );

  Widget _result(AppLocalizations copy) {
    final theme = Theme.of(context);
    final run = _run!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(copy.waterSolved, style: theme.textTheme.headlineMedium),
        ),
        const SizedBox(height: 12),
        SessionScoreCard(
          points: run.points,
          tone: ScoreCardTone.tertiary,
          details: [
            Text(copy.waterResult(run.moves, run.puzzle.solution.length)),
            if (run.board.solved && run.moves <= run.puzzle.solution.length)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_rounded,
                      color: Color(0xfff59e0b),
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        copy.resultOptimal,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        ResultInsights(
          game: GameDefinition.water,
          score: run.points,
          maximum: 100,
        ),
        const SizedBox(height: 12),
        if (_temporary) ...[
          Text(copy.sessionOnlyResult),
          const SizedBox(height: 14),
        ],
        FilledButton(
          onPressed: storageLocked
              ? null
              : () {
                  if (_levelMode && _level < puzzleLevelCount) {
                    setState(() {
                      _level++;
                      _levelRecorded = false;
                    });
                    _start();
                  } else {
                    _start(freshSeed: true);
                  }
                },
          child: Text(_levelMode ? copy.puzzleNextLevel : copy.logicNext),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: storageLocked
              ? null
              : () => setState(() {
                  _session = null;
                  _stage = _Stage.setup;
                }),
          child: Text(copy.changeDifficulty),
        ),
      ],
    );
  }
}

/// The pouring tube lifts and tips toward the tube it pours into, then
/// settles back.
class _PourTilt extends StatelessWidget {
  const _PourTilt({
    super.key,
    required this.tick,
    required this.toRight,
    required this.child,
    this.target,
    this.color,
  });

  final int? tick;
  final bool toRight;
  final Widget child;

  /// The receiving tube, for drawing the stream of water into it.
  final GlobalKey? target;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (tick == null || Motion.still(context)) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(tick),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      builder: (context, t, child) {
        final arc = math.sin(t * math.pi);
        final stream = target, colour = color;
        if (stream != null && colour != null) {
          child = CustomPaint(
            foregroundPainter: _Stream(
              from: context,
              to: stream,
              colour: colour,
              t: t,
            ),
            child: child,
          );
        }
        return Transform.translate(
          offset: Offset(0, -16 * arc),
          child: Transform.rotate(
            angle: (toRight ? 1 : -1) * .45 * arc,
            alignment: Alignment.topCenter,
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// The stream of water: from the tipped tube's mouth, a curve falling into
/// the receiving tube, thickest mid-pour.
class _Stream extends CustomPainter {
  _Stream({
    required this.from,
    required this.to,
    required this.colour,
    required this.t,
  });

  final BuildContext from;
  final GlobalKey to;
  final Color colour;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final source = from.findRenderObject() as RenderBox?;
    final target = to.currentContext?.findRenderObject() as RenderBox?;
    if (source == null ||
        target == null ||
        !source.attached ||
        !target.attached ||
        t < .2 ||
        t > .85) {
      return;
    }
    final mouth = Offset(size.width / 2, 0);
    final landing = source.globalToLocal(
      target.localToGlobal(Offset(target.size.width / 2, 10)),
    );
    final flow = math.sin((t - .2) / .65 * math.pi);
    final control = Offset((mouth.dx + landing.dx) / 2, mouth.dy - 30);
    final path = Path()
      ..moveTo(mouth.dx, mouth.dy)
      ..quadraticBezierTo(control.dx, control.dy, landing.dx, landing.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = colour.withValues(alpha: .9)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2 + 5 * flow,
    );
  }

  @override
  bool shouldRepaint(_Stream old) => old.t != t;
}
