import 'dart:math' as math;
import '../../core/design/kids_mode.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../core/design/game_thumbnail.dart';
import '../../core/design/finite_motion.dart';
import '../../core/design/motion.dart';
import '../../core/platform/review_prompt.dart';
import 'round_review_action.dart';
import 'answer_feedback.dart';
import '../../core/design/skill_palette.dart';
import '../../core/storage/game_history.dart';
import 'active_training_clock.dart';
import 'choice_run.dart';
import 'board_kit.dart';
import 'timed_choice.dart';
import 'play/play.dart';
import 'play_effects.dart';
import 'puzzle_level_ui.dart';
import 'puzzle_levels.dart';
import 'result_insights.dart';
import 'seeded_random.dart';
import 'session_storage_notice.dart';
import 'session_storage_state.dart';
import '../../core/design/mascot.dart';
import '../../core/audio/haptics.dart';
import '../../core/design/rive_art.dart';

typedef ChoiceSessionActions<S> = ({
  Future<S?> Function() active,
  Future<S?> Function() latest,
  Future<S> Function(int seed, int tier) start,
  Future<S> Function(S session, String action, int elapsed) save,
  Future<S> Function(S session, int elapsed) saveTime,
  Future<void> Function(S session) discard,
});

enum _Stage { setup, puzzle, paused, result }

/// One board of a choice game on the shared play frame.
@immutable
class PlayRound {
  const PlayRound({
    required this.ask,
    required this.board,
    this.asks = const [],
    this.minBoard = 200,
    this.said,
    this.action,
    this.extras,
    this.time,
    this.figure,
    this.figureLabel,
    this.score,
    this.lives,
    this.progress,
    this.auto = true,
    this.hold = 900,
    this.wait,
  });

  /// The question, or after a wrong answer the reason.
  final PlayAsk ask;

  /// Other texts [ask] can turn into on this board; their room is kept.
  final List<PlayAsk> asks;
  final Widget board;
  final double minBoard;

  /// The verdict in words for screen readers, once there is one.
  final String? said;

  /// For boards that need a button besides their pieces.
  final Widget? action, extras;
  final PlayTime? time;

  /// What the HUD counts when it is not the rounds: the item in a stream,
  /// the cells of a grid. [figureLabel] is for screen readers.
  final String? figure, figureLabel;
  final int? score;
  final (int, int)? lives;

  /// How full the HUD's line is, 0..1, instead of the finished rounds.
  final double? progress;

  /// False where a right answer still leaves something to read.
  final bool auto;

  /// How long a right answer stays, in milliseconds.
  final double hold;

  /// A pause the player has to sit out, and what the board turns into after
  /// it.
  final (Duration, PlayRound)? wait;
}

class ChoiceTrainingScreen<
  R extends RoundRun,
  S extends RoundCheckpoint<R>,
  C extends Exception
>
    extends StatefulWidget {
  const ChoiceTrainingScreen({
    super.key,
    required this.initialSeed,
    required this.title,
    required this.introduction,
    required this.tierDescription,
    required this.resultTitle,
    required this.resultSummary,
    this.resultDetail,
    required this.practice,
    this.buildBoard,
    this.playRound,
    required this.actions,
    this.setupExtra,
    this.responseAction,
    this.advanceLabel,
    this.showRoundProgress = true,
    this.levelStore,
    this.levelGameId,
    this.ruleLine,
    this.levelDifficulty,
    this.progress,
    this.par,
    this.itemMarks,
  }) : assert(buildBoard != null || playRound != null);

  final int initialSeed;
  final String title;
  final String introduction;
  final String Function(int index) tierDescription;
  final String resultTitle;
  final String Function(AppLocalizations, R) resultSummary;

  /// An extra result line from the run and its measured active time.
  final String? Function(AppLocalizations, R, int? activeMs)? resultDetail;
  final R Function() practice;

  /// The board as a column of widgets on the older skin.
  final List<Widget> Function(BuildContext, R, ValueChanged<String>?)?
  buildBoard;

  /// The board on the shared play frame (docs/GAME_PLAY_UI.md). Setup, pause
  /// and result follow by themselves.
  final PlayRound Function(BuildContext, R, ValueChanged<String>?)? playRound;
  final ChoiceSessionActions<S> actions;
  final Widget Function(BuildContext context, bool storageLocked)? setupExtra;
  final String Function(String action, int? milliseconds)? responseAction;
  final String Function(AppLocalizations, R)? advanceLabel;
  final bool showRoundProgress;

  /// Numbered-level progress store and the game key it uses. When both are
  /// present the setup stage offers a Levels mode beside free play.
  final PuzzleLevelStore? levelStore;
  final String? levelGameId;

  /// One-line rule reminder shown above the board while playing.
  final String? Function(AppLocalizations copy)? ruleLine;

  /// How hard a seed is at a tier (bigger is harder), so numbered levels
  /// climb inside each tier as well as between tiers.
  final double Function(int seed, int tier)? levelDifficulty;

  /// How much of the current board is solved (0-1), shown as a bar.
  final double? Function(R run)? progress;

  /// The fewest moves for the current board, shown as "Par N".
  final int? Function(R run)? par;

  /// Right and wrong per item for games whose round holds many of them; the
  /// result shows these instead of the rounds.
  final List<bool> Function(R run)? itemMarks;

  @override
  State<ChoiceTrainingScreen<R, S, C>> createState() =>
      _ChoiceTrainingScreenState<R, S, C>();
}

class _ChoiceTrainingScreenState<
  R extends RoundRun,
  S extends RoundCheckpoint<R>,
  C extends Exception
>
    extends SessionStorageState<ChoiceTrainingScreen<R, S, C>, C> {
  final _clock = ActiveTrainingClock();
  final _scroll = ScrollController();
  late final AppLifecycleListener _lifecycle;
  late int _seed = widget.initialSeed;
  var _stage = _Stage.setup;
  var _tier = 0;
  var _levelMode = false;
  final _roundResults = <int, bool>{};

  /// Kids mode: the one extra try for this question is used up.
  bool _kidsRetryUsed = false;

  /// Kids mode: show "Try again!" above the board.
  bool _kidsHint = false;

  /// Kids mode was on for an answer in the current session.
  bool _kidsTouched = false;
  final _scoreKey = GlobalKey();
  final _orbArrivals = ValueNotifier<int>(0);
  var _goTick = 0;
  var _dotIdle = 0;
  final _latencies = <int>[];
  var _fastCandidate = false;

  /// Right answers in a row up to the latest graded round.
  int _streak() {
    var streak = 0;
    for (var i = _run?.round ?? 0; i >= 0; i--) {
      if (_roundResults[i] != true) break;
      streak++;
    }
    return streak;
  }

  var _level = 1;
  var _completedLevels = <int>{};
  var _levelStars = <int, int>{};
  var _levelsLoaded = false;
  var _levelRecorded = false;
  bool _practice = false;
  bool _freshCue = false;
  Stopwatch? _latency;
  Timer? _browserBlur;
  R? _run;
  SkillColors? _skill;
  var _combo = 0;
  S? _active;
  S? _latest;

  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: _becameInactive,
      onHide: _pause,
      onResume: _becameActive,
    );
    HardwareKeyboard.instance.addHandler(_pauseKey);
    _load();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_pauseKey);
    _lifecycle.dispose();
    _browserBlur?.cancel();
    _clock.stop();
    _latency?.stop();
    _scroll.dispose();
    _orbArrivals.dispose();
    super.dispose();
  }

  Future<void> _write(Future<void> Function() action, {bool opening = false}) =>
      storeSession(action, opening: opening, retainForRetry: true);

  Future<void> _load() => _write(() async {
    final current = await widget.actions.active();
    final latest = await widget.actions.latest();
    if (!mounted) return;
    setState(() {
      _active = current;
      _latest = latest;
      _run = current?.replay();
      _finishLatency();
      _freshCue = false;
      _practice = false;
      _clock.restore(current?.activeMs);
      _stage = current == null ? _Stage.setup : _Stage.paused;
      if (current != null) {
        _seed = current.seed;
        _tier = current.tierIndex;
      } else if (latest != null) {
        // Start where the player left off last time.
        _tier = latest.tierIndex;
      }
    });
    _top();
  }, opening: true);

  Future<void> _start() => _write(() async {
    _roundResults.clear();
    _latencies.clear();
    if (_levelMode) {
      _tier = puzzleTierIndex(_level, 3);
      _seed = rampedPuzzleSeed(_level, 3, widget.levelDifficulty);
    }
    final session = await widget.actions.start(_seed, _tier);
    if (!mounted) return;
    setState(() {
      _active = session;
      _run = session.replay();
      final fresh =
          session.revision == 0 &&
          session.tierIndex == _tier &&
          session.seed == _seed;
      _seed = session.seed;
      _tier = session.tierIndex;
      _clock.restore(session.activeMs);
      _stage = fresh && _foreground ? _Stage.puzzle : _Stage.paused;
      _freshCue = _stage == _Stage.puzzle;
      if (_stage == _Stage.puzzle && session.revision == 0) _goTick++;
    });
    _top();
    _startClock();
  });

  void _startPractice() {
    _roundResults.clear();
    _latencies.clear();
    setState(() {
      clearStorageNotice();
      _practice = true;
      _run = widget.practice();
      _stage = _Stage.puzzle;
    });
    _top();
  }

  /// Scrolls back to the top; longer distances take a little longer.
  bool get _levelsOn => widget.levelStore != null && widget.levelGameId != null;

  Future<void> _loadLevels() async {
    if (!_levelsOn || _levelsLoaded) return;
    final done = await widget.levelStore!.loadPuzzleLevels(widget.levelGameId!);
    final stars = await widget.levelStore!.loadLevelStars(widget.levelGameId!);
    if (!mounted) return;
    setState(() {
      _completedLevels = done;
      _levelStars = stars;
      _levelsLoaded = true;
    });
  }

  void _recordLevel() {
    if (!_levelMode || _practice || _levelRecorded || !_levelsOn) return;
    _levelRecorded = true;
    _completedLevels = {..._completedLevels, _level};
    final stars = ResultStars.earned(_run?.points ?? 0);
    if (stars > (_levelStars[_level] ?? 0)) {
      _levelStars = {..._levelStars, _level: stars};
    }
    widget.levelStore!.completePuzzleLevel(
      widget.levelGameId!,
      _level,
      stars: stars,
    );
  }

  void _top() {
    if (!_scroll.hasClients) return;
    final duration = Motion.forDistance(context, _scroll.offset);
    if (duration == Duration.zero || _scroll.offset == 0) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(
        0,
        duration: duration,
        curve: MotionToken.fastSpatial.curve,
      );
    }
  }

  void _startClock() {
    if (_foreground && _stage == _Stage.puzzle && !_run!.reviewing) {
      _clock.start();
      if (_freshCue && widget.responseAction != null) {
        _freshCue = false;
        final watch = Stopwatch();
        _latency = watch;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _latency == watch && _foreground) watch.start();
        });
      }
    }
  }

  int? _finishLatency() {
    final watch = _latency;
    _latency = null;
    if (watch == null || !watch.isRunning) return null;
    watch.stop();
    return _foreground ? watch.elapsedMilliseconds : null;
  }

  void _act(String action) {
    if (_stage != _Stage.puzzle ||
        storageLocked ||
        _active?.canEdit == false ||
        !_run!.canApply(action)) {
      return;
    }
    if (_practice) {
      setState(() => _run!.apply(action));
      if (action == ChoiceRun.advanceAction) _top();
      _feedback();
      return;
    }
    final advancing = action == ChoiceRun.advanceAction;
    if (advancing) {
      _kidsRetryUsed = false;
      _kidsHint = false;
    } else if (kidsMode.value) {
      _kidsTouched = true;
      if (!_kidsRetryUsed) {
        // Try the answer on a copy first: a wrong one is not saved, the
        // child just gets one more go at the same question.
        final probe = _active!.replay();
        if (probe.apply(action) && probe.reviewing && !probe.correct) {
          setState(() {
            _kidsRetryUsed = true;
            _kidsHint = true;
          });
          FeedbackAudio.play(context, FeedbackCue.review);
          Haptics.miss();
          return;
        }
      }
      _kidsHint = false;
    }
    final previous = _active!;
    final elapsed = _clock.stop()!;
    final latency = _finishLatency();
    if (!advancing && latency != null) {
      // "Fast" means well under this player's own median so far.
      final sorted = [..._latencies]..sort();
      // Only timed games (they record response times) praise speed; in
      // puzzles, taking time to think is the point.
      _fastCandidate =
          widget.responseAction != null &&
          sorted.length >= 3 &&
          latency < sorted[sorted.length ~/ 2] * .65;
      _latencies.add(latency);
    }

    final recorded = advancing
        ? action
        : widget.responseAction?.call(action, latency) ?? action;
    _write(() async {
      final saved = await widget.actions.save(previous, recorded, elapsed);
      if (!mounted) return;
      setState(() {
        _run = saved.replay();
        if (saved.completedMs != null) {
          if (_kidsTouched || kidsMode.value) {
            final id = GameSkillScope.gameOf(context)?.id;
            if (id != null) markKidsSession(id, saved.id);
          }
          _kidsTouched = false;
          _recordLevel();
          _active = null;
          _latest = saved;
          _stage = _Stage.puzzle;
        } else {
          _active = saved;
        }
      });
      if (advancing) {
        _freshCue = _stage == _Stage.puzzle && _foreground;
        _top();
      }
      _startClock();
      _feedback();
    });
  }

  void _feedback() {
    if (_foreground && _stage == _Stage.puzzle && _run!.reviewing) {
      // Each skill has its own success sound; games outside a skill scope
      // (previews) keep the shared cues.
      final skill = GameSkillScope.maybeOf(context);
      if (skill != null) {
        _combo = _run!.correct ? _combo + 1 : 0;
        FeedbackAudio.answer(
          context,
          skill,
          correct: _run!.correct,
          combo: _combo,
        );
      } else {
        FeedbackAudio.outcome(context, correct: _run!.correct);
      }
    }
  }

  void _becameInactive() {
    if (!kIsWeb) {
      unawaited(_pause());
      return;
    }
    if (_stage != _Stage.puzzle || _run!.complete) return;
    _finishLatency();
    _freshCue = false;
    _clock.stop();
    // Flutter Web can briefly lose view focus during a DOM tab handoff.
    _browserBlur?.cancel();
    _browserBlur = Timer(const Duration(milliseconds: 180), () {
      _browserBlur = null;
      if (mounted && !_foreground) unawaited(_pause());
    });
  }

  void _becameActive() {
    if (_browserBlur == null) return;
    _browserBlur?.cancel();
    _browserBlur = null;
    if (!storageLocked) _startClock();
  }

  Future<void> _pause() async {
    _browserBlur?.cancel();
    _browserBlur = null;
    if (_stage != _Stage.puzzle || _run!.complete) return;
    _finishLatency();
    _freshCue = false;
    final time = _clock.stop();
    setState(() => _stage = _Stage.paused);
    _top();
    final active = _active;
    if (active == null ||
        time == null ||
        time == active.activeMs ||
        storageLocked) {
      return;
    }
    await _write(() async {
      final saved = await widget.actions.saveTime(active, time);
      if (mounted) {
        setState(() {
          _active = saved;
          _run = saved.replay();
        });
      }
    });
  }

  void _resume() {
    if (!_foreground) return;
    setState(() => _stage = _Stage.puzzle);
    _top();
    _startClock();
  }

  Future<void> _leave() async {
    if (_stage != _Stage.puzzle || storageLocked) return;
    await _pause();
    if (mounted && saveStatus == null) Navigator.pop(context);
  }

  void _setup() {
    setState(() {
      _stage = _Stage.setup;
      _run = null;
      _practice = false;
      _clock.restore(null);
    });
    _top();
  }

  Future<void> _discard(AppLocalizations copy) async {
    if (_practice) {
      _setup();
      return;
    }
    final active = _active!;
    final cancel = MaterialLocalizations.of(context).cancelButtonLabel;
    final confirmed = widget.playRound != null
        ? await confirmPlay(
            context,
            title: copy.discardTitle,
            body: copy.quitBody,
            stay: cancel,
            go: copy.discardSession,
          )
        : await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(copy.discardTitle),
              content: Text(copy.quitBody),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(cancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(copy.discardSession),
                ),
              ],
            ),
          );
    if (confirmed != true || !mounted) return;
    await _write(() async {
      await widget.actions.discard(active);
      if (!mounted) return;
      _active = null;
      _setup();
    });
  }

  bool _pauseKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        _stage != _Stage.puzzle ||
        _run == null ||
        _run!.complete ||
        storageLocked ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent != true) {
      return false;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.keyP || key == LogicalKeyboardKey.escape) {
      _pause();
      return true;
    }
    return false;
  }

  Widget _reviewAction(AppLocalizations copy, bool locked) {
    final run = _run!;
    final streak = _streak();
    final praise = [copy.praise1, copy.praise2, copy.praise3];
    final misses = [copy.miss1, copy.miss2];
    return RoundReviewAction(
      // Duolingo-style sheet: same green/coral in every game.
      outcome: run is TimedChoiceRun && run.lastExpired
          ? RoundOutcome.timeUp
          : run.correct
          ? RoundOutcome.right
          : RoundOutcome.wrong,
      title: run is TimedChoiceRun && run.lastExpired
          ? copy.timeUp
          : run.correct
          ? (streak >= 5
                ? copy.praiseStreak5
                : streak >= 3
                ? copy.praiseStreak3
                : praise[run.round % praise.length])
          : misses[run.round % misses.length],
      button: FilledButton(
        autofocus: true,
        onPressed: locked
            ? null
            : () {
                if (_practice && run.complete) {
                  _setup();
                } else if (run.complete) {
                  setState(() => _stage = _Stage.result);
                  _top();
                  FeedbackAudio.play(context, FeedbackCue.complete);
                } else {
                  _act(ChoiceRun.advanceAction);
                }
              },
        child: Text(
          _practice && run.complete
              ? copy.practiceDone
              : run.complete
              ? copy.viewResults
              : widget.advanceLabel?.call(copy, run) ?? copy.sequenceNextRound,
        ),
      ),
    );
  }

  final _contentKey = GlobalKey();
  double _viewportHeight = 0;
  double _boardGap = 0;

  /// Records the visible height for [_measureGap]; adds no minimum height.
  double _trackViewport(double height) {
    _viewportHeight = height;
    if (_centred) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureGap());
    }
    return 0;
  }

  /// Sets the board gap so the board sits in the middle of the free space.
  void _measureGap() {
    // Keep the board still while an answer is being reviewed.
    if (!mounted || !_centred || (_run?.reviewing ?? false)) return;
    final box = _contentKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final content = box.size.height - _boardGap;
    final target = ((_viewportHeight - 50 - content) * .45).clamp(0.0, 400.0);
    if ((target - _boardGap).abs() > 4) setState(() => _boardGap = target);
  }

  /// Candy Pop boards are centred vertically while a question is shown.
  bool get _centred =>
      _stage == _Stage.puzzle &&
      BoardSkin.candyPopGames.contains(GameSkillScope.gameOf(context)?.id);

  /// Candy Pop games play on a full-screen skill-coloured background.
  Widget _playBackdrop(Widget child) {
    final game = GameSkillScope.gameOf(context);
    final skill = GameSkillScope.maybeOf(context);
    if (_stage != _Stage.puzzle ||
        skill == null ||
        !BoardSkin.candyPopGames.contains(game?.id) ||
        MediaQuery.highContrastOf(context)) {
      return child;
    }
    return CandyBackdrop(skill: skill, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final locked = storageLocked;
    _skill = MediaQuery.highContrastOf(context)
        ? null
        : GameSkillScope.maybeOf(context)?.colors(Theme.of(context).brightness);
    return PopScope<void>(
      canPop: !locked && (_stage != _Stage.puzzle || _active == null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: widget.playRound != null
          ? PlayTheme(
              child: Builder(
                builder: (context) => switch (_stage) {
                  _Stage.setup => _playSetup(copy, locked),
                  _Stage.puzzle => _playPuzzle(context, copy, locked),
                  _Stage.paused => _playPaused(copy, locked),
                  _Stage.result => _playResult(context, copy),
                },
              ),
            )
          : Scaffold(
              appBar: AppBar(
                title: Text(widget.title),
                backgroundColor: _skill?.tint,
                foregroundColor: _skill?.ink,
                bottom: _stage == _Stage.puzzle && _run != null
                    ? PreferredSize(
                        preferredSize: const Size.fromHeight(4),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(
                            end:
                                (_run!.round + (_run!.complete ? 1 : 0)) /
                                _run!.roundCount,
                          ),
                          duration: const Duration(milliseconds: 300),
                          builder: (context, value, _) =>
                              LinearProgressIndicator(
                                value: value,
                                minHeight: 4,
                                color: _skill?.glow,
                                backgroundColor: Colors.transparent,
                              ),
                        ),
                      )
                    : null,
                actions: [
                  if (_stage == _Stage.puzzle && Motion.celebrate(context))
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Mascot(
                        key: ValueKey('dot-${_run?.round}-${_run?.reviewing}'),
                        mood: _run?.reviewing == true
                            ? (_run!.correct
                                  ? MascotMood.happy
                                  : MascotMood.sad)
                            : MascotMood.hello,
                        size: 30,
                      ),
                    ),
                  if (_stage == _Stage.puzzle)
                    IconButton(
                      tooltip: copy.gameRules,
                      icon: const Icon(Icons.help_outline_rounded),
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        showDragHandle: true,
                        isScrollControlled: true,
                        builder: (context) => SafeArea(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ChoiceHeading(copy.gameRules),
                                const SizedBox(height: 8),
                                Text(widget.introduction),
                                const SizedBox(height: 8),
                                Text(widget.tierDescription(_tier)),
                                const SizedBox(height: 12),
                                Text(
                                  copy.gameRulesKeys,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_stage == _Stage.puzzle && !_run!.complete)
                    IconButton(
                      tooltip: copy.pause,
                      onPressed: locked ? null : _pause,
                      icon: const Icon(Icons.pause_circle_outline),
                    ),
                ],
              ),
              bottomNavigationBar:
                  _stage == _Stage.puzzle &&
                      _run?.reviewing == true &&
                      _active?.canEdit != false
                  ? _reviewAction(copy, locked)
                  : null,
              body: _playBackdrop(
                SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 580),
                      child: LayoutBuilder(
                        builder: (context, viewport) => SingleChildScrollView(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: _trackViewport(viewport.maxHeight),
                            ),
                            child: Column(
                              key: _contentKey,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (storageBusy)
                                  const ExcludeSemantics(
                                    child: LinearProgressIndicator(
                                      minHeight: 2,
                                    ),
                                  )
                                else
                                  const SizedBox(height: 2),
                                if (saveStatus case final status?)
                                  SessionStorageNotice(
                                    status: status,
                                    reload: _load,
                                    retry: retryStoredSession,
                                  ),
                                const SizedBox(height: 12),
                                // Stages morph into each other: the finished board
                                // shrinks away as the score card grows in.
                                AnimatedSwitcher(
                                  duration: Motion.of(
                                    context,
                                    MotionToken.spatial,
                                  ),
                                  switchInCurve: Motion.curve(
                                    context,
                                    MotionToken.spatial,
                                  ),
                                  switchOutCurve: Curves.easeIn,
                                  layoutBuilder: (current, previous) => Stack(
                                    alignment: Alignment.topCenter,
                                    children: [...previous, ?current],
                                  ),
                                  transitionBuilder: (child, animation) =>
                                      FadeTransition(
                                        opacity: animation,
                                        child: ScaleTransition(
                                          scale: Tween(
                                            begin: .92,
                                            end: 1.0,
                                          ).animate(animation),
                                          child: child,
                                        ),
                                      ),
                                  child: Column(
                                    key: ValueKey(_stage),
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: switch (_stage) {
                                      _Stage.setup => _options(copy, locked),
                                      _Stage.puzzle => _puzzle(copy, locked),
                                      _Stage.paused => _paused(copy, locked),
                                      _Stage.result => _result(copy),
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  // On the shared play frame ------------------------------------------------

  Widget? _playNotice() => switch (saveStatus) {
    final status? => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SessionStorageNotice(
        status: status,
        reload: _load,
        retry: retryStoredSession,
      ),
    ),
    null => null,
  };

  Widget _playSetup(AppLocalizations copy, bool locked) => PlayPage(
    title: widget.title,
    aside: const PlayArt(),
    buttons: _startButtons(copy, locked),
    children: [
      ?_playNotice(),
      PlayRule(widget.introduction),
      ..._choices(copy, locked),
    ],
  );

  List<bool> _marks(R run) => run is MarkedRun
      ? (run as MarkedRun).marks
      : [for (var i = 0; i <= run.round; i++) ?_roundResults[i]];

  Widget _playPuzzle(BuildContext context, AppLocalizations copy, bool locked) {
    final run = _run!;
    if (run.reviewing) _roundResults[run.round] = run.correct;
    final exhausted = _active?.canEdit == false;
    final play = widget.playRound!(
      context,
      run,
      locked || exhausted || run.reviewing ? null : _act,
    );
    final done = _practice && run.complete;
    void go() {
      if (done) {
        _setup();
      } else if (run.complete) {
        setState(() => _stage = _Stage.result);
        FeedbackAudio.play(context, FeedbackCue.complete);
      } else {
        _act(ChoiceRun.advanceAction);
      }
    }

    final rounds = !_practice && widget.showRoundProgress;
    final hint = _kidsHint
        ? copy.kidsTryAgain
        : [
            if (_levelMode && !_practice) copy.puzzleLevel(_level),
            ?widget.ruleLine?.call(copy),
            if (widget.par?.call(run) case final par?) copy.parOnly(par),
          ].join(' · ');
    Widget frame(PlayRound play) => PlayFrame(
      round: (_active?.seed ?? _latest?.seed, _practice, run.round),
      hud: PlayHud(
        onPause: locked || run.complete ? null : _pause,
        progress:
            play.progress ??
            widget.progress?.call(run) ??
            (run.round + (run.reviewing ? 1 : 0)) / run.roundCount,
        figure:
            play.figure ??
            (_practice
                ? copy.practice
                : widget.showRoundProgress
                ? '${run.round + 1}/${run.roundCount}'
                : null),
        figureLabel: play.figure != null
            ? play.figureLabel
            : _practice
            ? null
            : copy.sequenceRound(run.round + 1, run.roundCount),
        time: play.time,
        score: play.score,
        lives: play.lives,
      ),
      ask: hint.isEmpty || run.reviewing
          ? play.ask
          : PlayAsk(play.ask.title, note: play.ask.note, line: hint),
      asks: [
        ...play.asks,
        // The rule line goes once the board is judged; its room stays.
        if (hint.isNotEmpty && play.asks.isNotEmpty)
          PlayAsk(
            play.asks.first.title,
            note: play.asks.first.note,
            line: hint,
          ),
      ],
      board: play.board,
      minBoard: play.minBoard,
      verdict: run.reviewing ? run.correct : null,
      said: play.said,
      hold: play.hold,
      marks: rounds ? _marks(run) : const [],
      total: rounds ? run.roundCount : 0,
      action: play.action,
      extras: play.extras,
      next: PlayNext(
        label: done
            ? copy.practiceDone
            : run.complete
            ? copy.viewResults
            : widget.advanceLabel?.call(copy, run) ?? copy.sequenceNextRound,
        auto: !_practice && play.auto,
        go: locked && !run.complete ? null : go,
      ),
      notice: exhausted
          ? Column(
              children: [
                Text(copy.savedBoardMoveLimit),
                TextButton(
                  onPressed: locked ? null : () => _discard(copy),
                  child: Text(copy.discardSession),
                ),
              ],
            )
          : _playNotice(),
    );
    return PlayWait(
      duration: play.wait?.$1,
      builder: (context, over) => frame(over ? play.wait?.$2 ?? play : play),
    );
  }

  Widget _playPaused(AppLocalizations copy, bool locked) => PlayPause(
    title: widget.title,
    message: widget.showRoundProgress
        ? copy.sequenceRound(_run!.round + 1, _run!.roundCount)
        : copy.pauseHelp,
    notice: _playNotice(),
    onResume: locked ? null : _resume,
    onLeave: locked ? null : () => Navigator.maybePop(context),
    onDiscard: locked ? null : () => _discard(copy),
    discardLabel: _practice ? copy.practiceDone : null,
    rules: [widget.introduction, widget.tierDescription(_tier)],
  );

  Widget _playResult(BuildContext context, AppLocalizations copy) {
    final run = _run!;
    final items = widget.itemMarks?.call(run);
    final marks = items ?? _marks(run);
    final count = items?.length ?? run.roundCount;
    final known = marks.length == count;
    final right = marks.where((mark) => mark).length;
    return PlayResult(
      title: widget.resultTitle,
      figure: known ? '$right/$count' : copy.scoreCount(run.points, 100),
      figureLabel: known ? '' : null,
      marks: known ? marks : const [],
      total: known ? count : 0,
      lines: [
        widget.resultSummary(copy, run),
        ?widget.resultDetail?.call(copy, run, (_active ?? _latest)?.activeMs),
        copy.colorInAppScore(run.points),
      ],
      trailing: IconButton(
        tooltip: copy.resultShare,
        icon: const Icon(Icons.ios_share_rounded),
        onPressed: () => SharePlus.instance.share(
          ShareParams(text: copy.resultShareText(widget.title, run.points)),
        ),
      ),
      buttons: [
        FilledButton(
          onPressed: storageLocked ? null : _again,
          child: Text(
            _levelMode ? copy.puzzleNextLevel : copy.resultPlayAgain,
            textAlign: TextAlign.center,
          ),
        ),
        OutlinedButton(
          onPressed: _another,
          child: Text(copy.sequenceNew, textAlign: TextAlign.center),
        ),
        TextButton(
          onPressed: () =>
              Navigator.of(context).popUntil((route) => route.isFirst),
          child: Text(copy.resultHome, textAlign: TextAlign.center),
        ),
      ],
      more: [
        if (GameSkillScope.historyOf(context) case final load?)
          FutureBuilder(
            future: load(),
            builder: (context, snapshot) => _Comparison(
              points: run.points,
              history: snapshot.data ?? const [],
              color: PlayTheme.of(context).ink,
              quiet: true,
            ),
          ),
        if (GameSkillScope.gameOf(context) case final game?)
          ResultInsights(game: game, score: run.points, maximum: 100),
        if (_levelMode && _levelRecorded && _level < puzzleLevelCount) ...[
          const SizedBox(height: 12),
          Center(child: ResultStars(points: run.points)),
          PlayText(copy.levelUnlocked(_level + 1)),
        ],
      ],
    );
  }

  void _again() {
    if (_levelMode && _level < puzzleLevelCount) {
      _level++;
      _levelRecorded = false;
    } else {
      _seed = _seed % SeededRandom.maxSeed + 1;
    }
    _start();
  }

  void _another() {
    _seed = _seed % SeededRandom.maxSeed + 1;
    _setup();
  }

  List<Widget> _options(AppLocalizations copy, bool locked) {
    final game = GameSkillScope.gameOf(context);
    return [
      if (game != null) ...[
        // The square art sits on its own skill colour, so the banner never
        // crops it.
        GameSetupBanner(game: game),
        const SizedBox(height: 16),
      ],
      Text(widget.introduction, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 20),
      ..._choices(copy, locked),
      const SizedBox(height: 16),
      for (final (i, button) in _startButtons(copy, locked).indexed) ...[
        if (i == 1) const SizedBox(height: 8),
        button,
      ],
    ];
  }

  /// What can be chosen before a session: content, level or tier.
  List<Widget> _choices(AppLocalizations copy, bool locked) {
    final tiers = [copy.starter, copy.standard, copy.advanced];
    final calm = widget.playRound != null;
    return [
      if (widget.setupExtra case final buildExtra?) ...[
        buildExtra(context, locked),
        const SizedBox(height: 18),
      ],
      if (_levelsOn) ...[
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
          locked: locked,
          onModeChanged: (mode) => setState(() => _levelMode = mode),
          onLevelChanged: (level) => setState(() => _level = level),
        ),
        const SizedBox(height: 14),
      ],
      if (!_levelMode) ...[
        if (calm)
          Text(
            copy.difficulty,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          )
        else
          ChoiceHeading(copy.difficulty),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: calm ? 8 : 0,
          alignment: calm ? WrapAlignment.center : WrapAlignment.start,
          children: [
            for (final (index, label) in tiers.indexed)
              ChoiceChip(
                selected: _tier == index,
                label: Text(label),
                onSelected: locked
                    ? null
                    : (_) => setState(() => _tier = index),
              ),
          ],
        ),
        const SizedBox(height: 12),
      ],
      Text(
        widget.tierDescription(_levelMode ? puzzleTierIndex(_level, 3) : _tier),
        textAlign: calm ? TextAlign.center : null,
      ),
    ];
  }

  List<Widget> _startButtons(AppLocalizations copy, bool locked) {
    return [
      FilledButton(onPressed: locked ? null : _start, child: Text(copy.start)),
      OutlinedButton(
        onPressed: !locked || saveStatus == SessionSaveStatus.unavailable
            ? _startPractice
            : null,
        child: Text(copy.tutorial),
      ),
      if (_latest != null)
        TextButton(
          onPressed: locked
              ? null
              : () {
                  setState(() {
                    _run = _latest!.replay();
                    _stage = _Stage.result;
                  });
                  _top();
                },
          child: Text(copy.lastResult),
        ),
    ];
  }

  List<Widget> _paused(AppLocalizations copy, bool locked) => [
    const _PauseBadge(),
    const SizedBox(height: 12),
    ChoiceHeading(copy.paused),
    const SizedBox(height: 8),
    if (widget.showRoundProgress)
      Text(copy.sequenceRound(_run!.round + 1, _run!.roundCount)),
    const SizedBox(height: 16),
    FilledButton(onPressed: locked ? null : _resume, child: Text(copy.resume)),
    TextButton(
      onPressed: locked ? null : () => _discard(copy),
      child: Text(_practice ? copy.practiceDone : copy.discardSession),
    ),
  ];

  List<Widget> _puzzle(AppLocalizations copy, bool locked) {
    final run = _run!;
    final exhausted = _active?.canEdit == false;
    if (run.reviewing) _roundResults[run.round] = run.correct;
    return [
      if (_practice || widget.showRoundProgress || _levelMode)
        Text(
          _practice
              ? copy.practice
              : _levelMode
              ? '${copy.puzzleLevel(_level)} · ${copy.sequenceRound(run.round + 1, run.roundCount)}'
              : copy.sequenceRound(run.round + 1, run.roundCount),
          style: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      if (!_practice &&
          widget.showRoundProgress &&
          run.roundCount > 2 &&
          run.round == run.roundCount - 1 &&
          !run.reviewing)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            copy.finalRound,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: const Color(0xffea580c),
            ),
          ),
        ),
      if (!_practice && widget.showRoundProgress) ...[
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RoundDots(
                    round: run.round,
                    count: run.roundCount,
                    results: _roundResults,
                  ),
                  const SizedBox(height: 6),
                  // Session progress only ever moves forward, right or wrong.
                  PuzzleProgressBar(
                    value: run.roundCount == 0
                        ? 0
                        : (run.round + (run.reviewing ? 1 : 0)) /
                              run.roundCount,
                    label: '',
                  ),
                ],
              ),
            ),
            if (Motion.celebrate(context))
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ExcludeSemantics(
                  child: Mascot(
                    // Remounting per answer makes Dot react exactly once.
                    key: ValueKey((run.round, run.reviewing, _dotIdle)),
                    mood: !run.reviewing
                        ? MascotMood.attention
                        : !run.correct
                        ? MascotMood.thinking
                        : _streak() >= 5
                        ? MascotMood.cheer
                        : MascotMood.happy,
                    size: 34,
                  ),
                ),
              ),
            ScorePill(
              key: _scoreKey,
              count: _roundResults.values.where((right) => right).length,
              bumps: _orbArrivals,
            ),
          ],
        ),
      ],
      const SizedBox(height: 8),
      if (exhausted) ...[
        Text(copy.savedBoardMoveLimit),
        TextButton(
          onPressed: locked ? null : () => _discard(copy),
          child: Text(copy.discardSession),
        ),
        const SizedBox(height: 8),
      ],
      // First time with this game: point at where to start.
      if (_latest == null && !_practice && run.round == 0 && !run.reviewing)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FirstTapHint(label: copy.firstTapHint),
          ),
        ),
      if (!_practice && !run.reviewing)
        if (widget.progress?.call(run) case final done?)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: PuzzleProgressBar(
              value: done.clamp(0.0, 1.0),
              // More lights on than at the start reads as 0%, never below.
              label: copy.puzzleProgressPercent(
                (done.clamp(0.0, 1.0) * 100).round(),
              ),
              trailing: switch (widget.par?.call(run)) {
                final par? => copy.parOnly(par),
                null => null,
              },
            ),
          ),
      if (_kidsHint)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Semantics(
            liveRegion: true,
            child: PopIn(
              key: ValueKey('kids-hint-${run.round}'),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xfffff4d6),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xffffb800), width: 2),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.replay_rounded, color: Color(0xffb26b00)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        copy.kidsTryAgain,
                        style: const TextStyle(
                          color: Color(0xff7a4a00),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      if (widget.ruleLine?.call(copy) case final rule?)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              rule,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ),
        ),
      // Candy Pop: a measured gap centres the board in the space below the
      // round header, instead of leaving the lower half of the screen empty.
      if (_centred)
        AnimatedContainer(
          duration: Motion.still(context)
              ? Duration.zero
              : const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          height: _boardGap,
        ),
      Stack(
        clipBehavior: Clip.none,
        children: [
          AnswerFeedback(
            round: run.round,
            reviewing: run.reviewing,
            correct: run.correct,
            flyTarget: !_practice && widget.showRoundProgress
                ? _scoreKey
                : null,
            fast: _fastCandidate,
            onIdle: () => setState(() => _dotIdle++),
            onOrbsArrived: () {
              _orbArrivals.value++;
              if (mounted) FeedbackAudio.drum(context, hit: false);
            },
            // The board repaints alone while feedback effects animate around it.
            child: RepaintBoundary(
              child: BoardSkin(
                skill: GameSkillScope.maybeOf(context),
                child: Builder(
                  // A fresh context below the skin, so headings and buttons the
                  // board builds pick up the board theme.
                  builder: (context) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, part)
                          in widget
                              .buildBoard!(
                                context,
                                run,
                                locked || exhausted || run.reviewing
                                    ? null
                                    : _act,
                              )
                              .indexed)
                        // Keyed parts carry their own lifecycle (timers, flips) and
                        // stay exactly as built; the rest fade up in turn.
                        part.key != null
                            ? part
                            : _Stagger(index: i, child: part),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // A short "Go!" over the first board of a fresh session.
          if (_goTick > 0 &&
              run.round == 0 &&
              !run.reviewing &&
              !_practice &&
              Motion.celebrate(context))
            Positioned.fill(
              child: Center(
                child: CountdownCue(
                  key: ValueKey(_goTick),
                  go: copy.goCue,
                  color:
                      GameSkillScope.maybeOf(
                        context,
                      )?.colors(Theme.of(context).brightness).glow ??
                      Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
        ],
      ),
    ];
  }

  List<Widget> _result(AppLocalizations copy) {
    final run = _run!;
    return [
      ChoiceHeading(widget.resultTitle),
      const SizedBox(height: 12),
      _ResultCard(
        points: run.points,
        lines: [
          widget.resultSummary(copy, run),
          ?widget.resultDetail?.call(copy, run, (_active ?? _latest)?.activeMs),
        ],
      ),
      if (GameSkillScope.gameOf(context) case final insightsGame?)
        ResultInsights(game: insightsGame, score: run.points, maximum: 100),
      if (_levelMode && _levelRecorded && _level < puzzleLevelCount)
        _UnlockBanner(next: _level + 1, milestone: _level % 10 == 0),
      const SizedBox(height: 18),
      // One tap to go again at the same level; the setup screen stays one
      // button away for changing it.
      // After a moment the main button glows once to invite another go.
      InviteGlow(
        child: FilledButton.icon(
          onPressed: storageLocked ? null : _again,
          icon: const NudgeIcon(
            kind: NudgeKind.turn,
            child: Icon(Icons.replay_rounded),
          ),
          label: Text(_levelMode ? copy.puzzleNextLevel : copy.resultPlayAgain),
        ),
      ),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: _another, child: Text(copy.sequenceNew)),
      const SizedBox(height: 8),
      TextButton.icon(
        onPressed: () => SharePlus.instance.share(
          ShareParams(text: copy.resultShareText(widget.title, run.points)),
        ),
        icon: const NudgeIcon(
          kind: NudgeKind.lift,
          child: Icon(Icons.ios_share_rounded),
        ),
        label: Text(copy.resultShare),
      ),
      OutlinedButton.icon(
        onPressed: () =>
            Navigator.of(context).popUntil((route) => route.isFirst),
        icon: const Icon(Icons.home_outlined),
        label: Text(copy.resultHome),
      ),
    ];
  }
}

/// The result score in the game's skill colours, counting up once unless
/// the platform asks for reduced motion.
class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.points, required this.lines});

  final int points;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final skill = GameSkillScope.maybeOf(context)?.colors(theme.brightness);
    final background = skill?.tint ?? theme.colorScheme.primaryContainer;
    final foreground = skill?.ink ?? theme.colorScheme.onPrimaryContainer;
    final glow = skill?.glow ?? theme.colorScheme.primary;
    final card = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [background, Color.lerp(background, glow, .18)!],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: glow.withValues(alpha: .3)),
        boxShadow: [
          BoxShadow(
            color: glow.withValues(alpha: .25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ScoreRing(points: points, color: glow),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CountUp(
                      points: points,
                      builder: (value) => Text(
                        copy.colorInAppScore(value),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    ResultStars(points: points),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Summary lines arrive one after another (55 ms apart).
          for (final (i, line) in lines.indexed)
            _Stagger(
              index: i,
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(line, style: TextStyle(color: foreground)),
              ),
            ),
          if (GameSkillScope.historyOf(context) case final load?)
            FutureBuilder(
              future: load(),
              builder: (context, snapshot) => _Comparison(
                points: points,
                history: snapshot.data ?? const [],
                color: foreground,
              ),
            ),
        ],
      ),
    );
    // Dot peeks over the card's bottom edge: cheering a perfect score,
    // hopping for a good one, nodding otherwise.
    final withDot = Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ShineSweep(radius: 24, child: card),
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: AuroraOverlay(color: glow),
            ),
          ),
          if (GameSkillScope.gameOf(context) case final art?)
            Positioned(
              top: 10,
              right: 10,
              width: 78,
              height: 78,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Opacity(
                    opacity: .22,
                    child: GameThumbnail(game: art, radius: 18),
                  ),
                ),
              ),
            ),
          if (Motion.celebrate(context))
            Positioned.fill(child: SessionEndBurst(color: glow)),
          Positioned(
            bottom: -26,
            right: 16,
            child: Mascot(
              mood: points == 100
                  ? MascotMood.cheer
                  : points >= 80
                  ? MascotMood.happy
                  : MascotMood.hello,
              size: 52,
              interactive: true,
            ),
          ),
        ],
      ),
    );
    // A perfect score is the one result that gets confetti: the code-drawn
    // burst plus, with the Rive runtime, "Confetti Animation" by
    // sergeyz-GVQH4 (CC BY 4.0) for a couple of seconds.
    if (points < 90) return withDot;
    return CelebrationBurst(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          withDot,
          const Positioned.fill(child: IgnorePointer(child: _RiveConfetti())),
        ],
      ),
    );
  }
}

/// The score counts up in under a second; any tap on the screen shows the
/// final value at once, and buttons below stay usable throughout.
class _CountUp extends StatefulWidget {
  const _CountUp({required this.points, required this.builder});

  final int points;
  final Widget Function(int value) builder;

  @override
  State<_CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<_CountUp> {
  var _skipped = false;

  void _skip(PointerDownEvent _) {
    if (!_skipped && mounted) setState(() => _skipped = true);
  }

  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_route);
  }

  void _route(PointerEvent event) {
    if (event is PointerDownEvent) _skip(event);
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_route);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final instant = _skipped || Motion.still(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: Motion.still(context) ? widget.points.toDouble() : 0,
        end: widget.points.toDouble(),
      ),
      duration: instant
          ? Duration.zero
          : Motion.of(context, MotionToken.slowSpatial) * 1.4,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => widget.builder(value.round()),
    );
  }
}

/// Compares this result with the player's own earlier sessions of the
/// game: the change since last time, a personal-best badge and a small line
/// of the latest scores. Only sessions on the same scale are compared.
class _Comparison extends StatelessWidget {
  const _Comparison({
    required this.points,
    required this.history,
    required this.color,
    this.quiet = false,
  });

  final int points;
  final List<HistoryEntry> history;
  final Color color;

  /// Only the sentence; the page shows the badge and the bars itself.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final shares = [
      for (final e in history)
        if (e.maximum == 100) e.score,
    ];
    // The newest entry is this session once it has been saved.
    final earlier = shares.length > 1 ? shares.sublist(1) : const <int>[];
    if (earlier.isEmpty) return const SizedBox.shrink();
    final diff = points - earlier.first;
    final best = points > earlier.reduce(math.max);
    if (best) {
      ReviewPrompt.happyMoment(finishedSessions: shares.length);
      _celebrated(history.first.id);
    }
    if (quiet) {
      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: PlayText(
          diff == 0
              ? copy.resultSameAsLast
              : copy.resultVsLast(diff > 0 ? '+$diff' : '$diff'),
        ),
      );
    }
    final line = shares.take(10).toList().reversed.toList();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Text(
                    diff == 0
                        ? copy.resultSameAsLast
                        : copy.resultVsLast(diff > 0 ? '+$diff' : '$diff'),
                    style: TextStyle(color: color, fontWeight: FontWeight.w700),
                  ),
                  // A small "+N" rises and fades above an improvement.
                  if (diff > 0 && Motion.celebrate(context))
                    Positioned(
                      right: -6,
                      top: -4,
                      child: IgnorePointer(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 1100),
                          builder: (context, t, child) => Transform.translate(
                            offset: Offset(0, -26 * t),
                            child: Opacity(
                              opacity: (1 - t).clamp(0, 1),
                              child: child,
                            ),
                          ),
                          child: ExcludeSemantics(
                            child: Text(
                              '+$diff',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (best)
                CelebrationBurst(
                  child: Chip(
                    avatar: const Icon(Icons.star_rounded, size: 18),
                    label: Text(copy.resultPersonalBest),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
          if (line.length >= 3) ...[
            const SizedBox(height: 6),
            Semantics(
              label: copy.resultTrendLabel(line.length, line.join(', ')),
              excludeSemantics: true,
              child: SizedBox(
                height: 36,
                width: double.infinity,
                // The line draws itself left to right, then the newest
                // point pops.
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: Motion.still(context) ? 1 : 0, end: 1),
                  duration: Motion.still(context)
                      ? Duration.zero
                      : Motion.of(context, MotionToken.slowSpatial),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, _) =>
                      CustomPaint(painter: _Sparkline(line, color, t)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Plays the Rive confetti once over the result card, then removes it.
class _RiveConfetti extends StatefulWidget {
  const _RiveConfetti();

  @override
  State<_RiveConfetti> createState() => _RiveConfettiState();
}

class _RiveConfettiState extends State<_RiveConfetti> {
  Timer? _end;
  var _done = false;

  @override
  void initState() {
    super.initState();
    if (riveReady.value) {
      _end = Timer(const Duration(milliseconds: 2400), () {
        if (mounted) setState(() => _done = true);
      });
    }
  }

  @override
  void dispose() {
    _end?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _done || !Motion.celebrate(context)
      ? const SizedBox.shrink()
      : const RiveArt(
          asset: 'assets/rive/confetti.riv',
          fallback: SizedBox.shrink(),
        );
}

final _celebratedIds = <String>{};

/// Plays the personal-best haptic once per finished session.
void _celebrated(String id) {
  if (_celebratedIds.add(id)) Haptics.celebrate();
}

class _Sparkline extends CustomPainter {
  _Sparkline(this.values, this.color, [this.drawn = 1]);

  final List<int> values;
  final Color color;

  /// How much of the line is drawn (0 to 1); the last 30 % pops the dot.
  final double drawn;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / (values.length - 1);
    Offset at(int i) =>
        Offset(i * step, size.height - size.height * values[i] / 100);
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    final reach = (drawn / .8).clamp(0.0, 1.0);
    final shown = reach >= 1 ? path : _extract(path, reach);
    canvas.drawPath(
      shown,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    if (drawn <= .7) return;
    final pop = Curves.easeOutBack.transform(((drawn - .7) / .3).clamp(0, 1));
    canvas.drawCircle(at(values.length - 1), 4 * pop, Paint()..color = color);
  }

  static Path _extract(Path path, double fraction) {
    final out = Path();
    final metrics = path.computeMetrics().toList();
    final total = metrics.fold<double>(0, (sum, m) => sum + m.length);
    var left = total * fraction;
    for (final metric in metrics) {
      if (left <= 0) break;
      out.addPath(
        metric.extractPath(0, left.clamp(0, metric.length)),
        Offset.zero,
      );
      left -= metric.length;
    }
    return out;
  }

  @override
  bool shouldRepaint(_Sparkline old) =>
      old.values != values || old.drawn != drawn;
}

class ChoiceHeading extends StatelessWidget {
  const ChoiceHeading(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: switch (BoardSkin.of(context)) {
      final skin? => PromptCard(label: label, data: skin),
      null => Text(label, style: Theme.of(context).textTheme.headlineSmall),
    },
  );
}

/// One result line sliding up and fading in, [index] × 55 ms after the
/// card appears (effects tokens; still under reduced motion).
class _Stagger extends StatelessWidget {
  const _Stagger({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Motion.still(context)) return child;
    final each = Motion.of(context, MotionToken.slowEffects).inMilliseconds;
    final delay = 55 * index;
    final total = delay + each;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      builder: (context, t, child) {
        final local = ((t * total - delay) / each).clamp(0.0, 1.0);
        final eased = MotionToken.slowEffects.curve.transform(local);
        return Opacity(
          opacity: eased,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - eased)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// A big pause symbol in a soft skill-coloured disc that pops in once.
class _PauseBadge extends StatelessWidget {
  const _PauseBadge();

  @override
  Widget build(BuildContext context) {
    final glow =
        GameSkillScope.maybeOf(
          context,
        )?.colors(Theme.of(context).brightness).glow ??
        Theme.of(context).colorScheme.primary;
    return ExcludeSemantics(
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: Motion.still(context) ? 1 : 0, end: 1),
          duration: const Duration(milliseconds: 520),
          curve: Curves.elasticOut,
          builder: (context, t, child) =>
              Transform.scale(scale: .5 + .5 * t, child: child),
          child: Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  glow.withValues(alpha: .35),
                  glow.withValues(alpha: .1),
                ],
              ),
              border: Border.all(color: glow.withValues(alpha: .5), width: 2),
            ),
            child: Icon(Icons.pause_rounded, size: 52, color: glow),
          ),
        ),
      ),
    );
  }
}

/// "Level N unlocked": a lock shakes, springs open and the next level pops;
/// every tenth level adds a milestone cheer and confetti.
class _UnlockBanner extends StatelessWidget {
  const _UnlockBanner({required this.next, required this.milestone});

  final int next;
  final bool milestone;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final glow =
        GameSkillScope.maybeOf(
          context,
        )?.colors(Theme.of(context).brightness).glow ??
        Theme.of(context).colorScheme.primary;
    final still = Motion.still(context);
    Widget banner = TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 900),
      builder: (context, t, _) {
        final open = t > .5;
        final shake = open ? 0.0 : math.sin(t * math.pi * 10) * .25;
        final pop = open
            ? Curves.elasticOut.transform(((t - .5) / .5).clamp(0.0, 1.0))
            : 0.0;
        return Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: glow.withValues(alpha: .14),
            border: Border.all(color: glow.withValues(alpha: .45)),
          ),
          child: Row(
            children: [
              Transform.rotate(
                angle: shake,
                child: Transform.scale(
                  scale: open ? .8 + .4 * pop : 1,
                  child: Icon(
                    open ? Icons.lock_open_rounded : Icons.lock_rounded,
                    color: open ? const Color(0xfff59e0b) : glow,
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  milestone
                      ? '${copy.levelMilestone} ${copy.levelUnlocked(next)}'
                      : copy.levelUnlocked(next),
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (milestone && Motion.celebrate(context)) {
      banner = CelebrationBurst(child: banner);
    }
    return banner;
  }
}
