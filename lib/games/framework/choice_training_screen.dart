import 'dart:math' as math;
import '../../core/design/kids_mode.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/primary_navigation.dart';
import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../core/design/motion.dart';
import '../../core/platform/review_prompt.dart';
import '../../core/design/skill_palette.dart';
import '../../core/storage/game_history.dart';
import 'active_training_clock.dart';
import 'choice_run.dart';
import 'result_widgets.dart';
import 'play/play.dart';
import 'puzzle_level_ui.dart';
import 'puzzle_levels.dart';
import 'result_insights.dart';
import 'seeded_random.dart';
import 'session_storage_notice.dart';
import 'session_storage_state.dart';
import '../../core/audio/haptics.dart';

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
    required this.playRound,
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
  });

  final int initialSeed;
  final String title;
  final String introduction;
  final String Function(int index) tierDescription;
  final String resultTitle;
  final String Function(AppLocalizations, R) resultSummary;

  /// An extra result line from the run and its measured active time.
  final String? Function(AppLocalizations, R, int? activeMs)? resultDetail;
  final R Function() practice;

  /// The board on the shared play frame (docs/GAME_PLAY_UI.md). Setup, pause
  /// and result follow by themselves.
  final PlayRound Function(BuildContext, R, ValueChanged<String>?) playRound;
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
    });
    _top();
    _startClock();
  });

  void _startPractice() {
    _roundResults.clear();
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
    final confirmed = await confirmPlay(
      context,
      title: copy.discardTitle,
      body: copy.quitBody,
      stay: cancel,
      go: copy.discardSession,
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

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final locked = storageLocked;
    return PopScope<void>(
      canPop: !locked && (_stage != _Stage.puzzle || _active == null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: PlayTheme(
        child: Builder(
          builder: (context) => switch (_stage) {
            _Stage.setup => _playSetup(copy, locked),
            _Stage.puzzle => _playPuzzle(context, copy, locked),
            _Stage.paused => _playPaused(copy, locked),
            _Stage.result => _playResult(context, copy),
          },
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
    final play = widget.playRound(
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
          onPressed: () {
            homeTabTick.value++;
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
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

  /// What can be chosen before a session: content, level or tier.
  List<Widget> _choices(AppLocalizations copy, bool locked) {
    final tiers = [copy.starter, copy.standard, copy.advanced];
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
        Text(
          copy.difficulty,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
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
        textAlign: TextAlign.center,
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
}

/// Compares this result with the player's own earlier sessions of the
/// game: the change since last time, a personal-best badge and a small line
/// of the latest scores. Only sessions on the same scale are compared.
class _Comparison extends StatelessWidget {
  const _Comparison({required this.points, required this.history});

  final int points;
  final List<HistoryEntry> history;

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
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: PlayText(
        diff == 0
            ? copy.resultSameAsLast
            : copy.resultVsLast(diff > 0 ? '+$diff' : '$diff'),
      ),
    );
  }
}

final _celebratedIds = <String>{};

/// Plays the personal-best haptic once per finished session.
void _celebrated(String id) {
  if (_celebratedIds.add(id)) Haptics.celebrate();
}

class ChoiceHeading extends StatelessWidget {
  const ChoiceHeading(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(label, style: Theme.of(context).textTheme.headlineSmall),
  );
}
