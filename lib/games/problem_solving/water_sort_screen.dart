import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/game_definition.dart';
import '../framework/play/play.dart';
import '../framework/session_storage_state.dart';
import '../framework/puzzle_level_ui.dart';
import '../framework/puzzle_levels.dart';
import '../framework/result_insights.dart';
import '../framework/result_widgets.dart';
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
  void startAtOnce() {
    if (_session != null) _resume();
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
      final confirmed = await confirmPlay(
        context,
        title: copy.waterRestart,
        body: copy.waterRestartHelp,
        stay: MaterialLocalizations.of(context).cancelButtonLabel,
        go: copy.waterRestart,
      );
      if (!mounted || _stage != _Stage.puzzle) return;
      if (!confirmed) {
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
    final confirmed = await confirmPlay(
      context,
      title: copy.quitTitle,
      body: copy.quitBody,
      stay: copy.keepPlaying,
      go: copy.quit,
    );
    if (!mounted) return;
    _confirming = false;
    if (confirmed) {
      Navigator.pop(context);
    } else if (!alreadyPaused &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _resume();
    }
  }

  Future<void> _discard(AppLocalizations copy) async {
    final session = _session;
    if (session == null || storageLocked) return;
    final confirmed = await confirmPlay(
      context,
      title: copy.discardTitle,
      body: copy.quitBody,
      stay: MaterialLocalizations.of(context).cancelButtonLabel,
      go: copy.discardSession,
    );
    if (!mounted || !confirmed) return;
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
    return PlayStages(
      skill: SkillAxis.problemSolving,
      canPop:
          !storageLocked &&
          (!_inProgress ||
              (_session != null &&
                  (_stage == _Stage.paused || _session!.activeMs == null))),
      onLeave: () => _leave(copy),
      onPause: _stage == _Stage.puzzle && !_run!.board.solved ? _pause : null,
      child: switch (_stage) {
        _Stage.setup => _setup(copy),
        _Stage.puzzle => _puzzle(copy),
        _Stage.paused => PlayPause(
          title: copy.waterTitle,
          message: _restored ? copy.waterRestored(_run!.moves) : copy.pauseHelp,
          notice: _storageNotice(copy),
          onResume: storageLocked ? null : _resume,
          onLeave: storageBusy ? null : () => Navigator.maybePop(context),
          onDiscard:
              _session != null &&
                  _session!.completedMs == null &&
                  !storageLocked
              ? () => _discard(copy)
              : null,
          rules: [copy.waterIntro],
        ),
        _Stage.result => _result(copy),
      },
    );
  }

  Widget? _storageNotice(AppLocalizations copy) => playNotice(
    status: saveStatus,
    busy: storageBusy,
    reload: _load,
    retry: _pending != null ? _save : retryStoredSession,
  );

  Widget _setup(AppLocalizations copy) {
    final temporary = saveStatus == SessionSaveStatus.unavailable || _temporary;
    final tier = _levelMode
        ? WaterTier.values[puzzleTierIndex(_level, WaterTier.values.length)]
        : _tier;
    return PlaySetup(
      title: copy.waterTitle,
      rule: copy.waterIntro,
      notice: _storageNotice(copy),
      locked: storageLocked,
      temporary: temporary,
      startLabel: copy.logicStart,
      onStart: () {
        if (temporary) {
          _temporary = true;
          clearStorageNotice();
        }
        _start();
      },
      onTutorial: storageLocked ? null : () => _start(practice: true),
      onLastResult: switch (_lastResult) {
        final result? => () => setState(() {
          _apply(result);
          _stage = _Stage.result;
        }),
        null => null,
      },
      children: [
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
          const SizedBox(height: 14),
        ],
        if (!_levelMode)
          TierPicker(
            values: WaterTier.values,
            selected: _tier,
            locked: storageLocked,
            onSelected: (tier) => setState(() => _tier = tier),
          ),
        const SizedBox(height: 8),
        PlayText(copy.waterDifficulty(tier.colors, tier.capacity)),
      ],
    );
  }

  Widget _puzzle(AppLocalizations copy) {
    final run = _run!;
    final board = run.board;
    final solved = board.solved;
    final open = !storageLocked && _pending == null && !solved;
    final notice = _notice;
    final percent = (board.progress * 100).round();
    final count = [
      if (_levelMode && !_practice) copy.puzzleLevel(_level),
      copy.waterMoves(run.moves),
      if (!_practice) copy.parOnly(run.puzzle.solution.length),
    ].join(' · ');
    PlayAsk ask(String title, String? note) =>
        PlayAsk(title, note: note, line: count);
    final rule = _practice ? copy.waterPracticeHelp : copy.ruleWaterSort;
    final feedback = switch (notice) {
      _Notice.empty => copy.waterEmptySource,
      _Notice.blocked => copy.waterBlocked,
      _Notice.moved => copy.waterPoured(_transferred),
      _Notice.undo => copy.waterUndone,
      _Notice.source || null => null,
    };
    return PlayFrame(
      round: (_seed, _tier, _practice, _level),
      hud: PlayHud(
        onPause: solved ? null : _pause,
        progress: board.progress,
        figure: '$percent%',
        figureLabel: copy.puzzleSortedPercent(percent),
      ),
      ask: solved
          ? ask(copy.waterSolved, null)
          : _atLimit
          ? PlayAsk(copy.waterHistoryLimit)
          : ask(
              _selected == null
                  ? copy.waterChooseSource
                  : copy.waterFrom(_selected! + 1),
              feedback ?? rule,
            ),
      asks: [
        ask(copy.waterFrom(1), copy.waterBlocked),
        ask(copy.waterChooseSource, rule),
      ],
      minBoard: board.tubes.length > 4 ? 330 : 200,
      board: Semantics(
        container: true,
        explicitChildNodes: true,
        liveRegion: feedback != null,
        label: feedback,
        child: LayoutBuilder(builder: (context, box) => _tubes(box, open)),
      ),
      verdict: solved ? true : null,
      said: solved ? saidVerdict(context, true, copy.waterSolved) : null,
      hold: 1800,
      action: OutlinedButton(
        onPressed: run.canUndo && open && !_atLimit ? _undo : null,
        child: Text(copy.waterUndo, textAlign: TextAlign.center),
      ),
      extras: TextButton(
        onPressed: !open
            ? null
            : _practice
            ? () => setState(() => _stage = _Stage.setup)
            : () => _restart(copy),
        child: Text(
          _practice ? copy.practiceDone : copy.waterRestart,
          textAlign: TextAlign.center,
        ),
      ),
      next: PlayNext(
        label: _practice ? copy.practiceDone : copy.viewResults,
        auto: !_practice,
        go: storageLocked
            ? null
            : () => setState(
                () => _stage = _practice ? _Stage.setup : _Stage.result,
              ),
      ),
      notice: _storageNotice(copy),
    );
  }

  /// All tubes at the largest size that fits.
  Widget _tubes(BoxConstraints box, bool open) {
    final board = _run!.board;
    final can = open && !_atLimit;
    final rects = packPieces(
      board.tubes.length,
      box.biggest,
      gap: 14,
      minAspect: board.capacity * .5,
      maxAspect: board.capacity * .82,
      maxWidth: 92,
      rtl: Directionality.of(context) == TextDirection.rtl,
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final (index, tube) in board.tubes.indexed)
          Positioned.fromRect(
            rect: rects[index],
            child: _PourTilt(
              key: _tubeKeys.putIfAbsent(index, GlobalKey.new),
              tick: _pour?.from == index ? _pourTick : null,
              toRight:
                  _pour != null &&
                  rects[_pour!.to].center.dx > rects[index].center.dx,
              target: _pour?.from == index ? _tubeKeys[_pour!.to] : null,
              color: _pour?.from == index && board.tubes[_pour!.to].isNotEmpty
                  ? WaterTube.pigment(board.tubes[_pour!.to].last)
                  : null,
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
                builder: (context, hovering, _) {
                  WaterTube glass({
                    Key? key,
                    bool selected = false,
                    VoidCallback? onPress,
                  }) => WaterTube(
                    key: key,
                    index: index,
                    volume: tube,
                    capacity: board.capacity,
                    selected: selected,
                    onPress: onPress,
                  );
                  return Draggable<int>(
                    data: index,
                    maxSimultaneousDrags: can && tube.isNotEmpty ? 1 : 0,
                    feedback: LiftedDrag(
                      child: PlayTheme(
                        skill: SkillAxis.problemSolving,
                        child: SizedBox.fromSize(
                          size: rects[index].size,
                          child: glass(selected: true),
                        ),
                      ),
                    ),
                    childWhenDragging: Opacity(opacity: .35, child: glass()),
                    child: glass(
                      key: ValueKey('water-tube-$index'),
                      selected: _selected == index || hovering.isNotEmpty,
                      onPress: can ? () => _pick(index) : null,
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _result(AppLocalizations copy) {
    final run = _run!;
    final par = run.puzzle.solution.length;
    return PlayResult(
      title: copy.waterSolved,
      onBack: () => Navigator.maybePop(context),
      figure: copy.scoreCount(run.points, 100),
      marks: const [true],
      total: 1,
      lines: [
        copy.waterResult(run.moves, par),
        if (run.board.solved && run.moves <= par) copy.resultOptimal,
        if (_temporary) copy.sessionOnlyResult,
      ],
      more: [
        const SizedBox(height: 12),
        ResultInsights(
          game: GameDefinition.water,
          score: run.points,
          maximum: 100,
        ),
      ],
      buttons: [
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
          child: Text(
            _levelMode ? copy.puzzleNextLevel : copy.logicNext,
            textAlign: TextAlign.center,
          ),
        ),
        OutlinedButton(
          onPressed: storageLocked
              ? null
              : () => setState(() {
                  _session = null;
                  _stage = _Stage.setup;
                }),
          child: Text(copy.changeDifficulty, textAlign: TextAlign.center),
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
