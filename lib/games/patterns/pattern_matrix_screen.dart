import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/game_definition.dart';
import '../framework/play/play.dart';
import '../framework/session_storage_state.dart';
import '../framework/tier_picker.dart';
import 'pattern_matrix_board.dart';
import 'pattern_matrix_rules.dart';
import 'pattern_matrix_session.dart';

enum _Stage { setup, puzzle, paused, result }

class PatternMatrixScreen extends StatefulWidget {
  const PatternMatrixScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.elapsedMilliseconds,
  });

  final int initialSeed;
  final PatternSessionStore store;
  final int Function()? elapsedMilliseconds;

  @override
  State<PatternMatrixScreen> createState() => _PatternMatrixScreenState();
}

class _PatternMatrixScreenState
    extends SessionStorageState<PatternMatrixScreen, PatternSessionConflict> {
  static final _practiceBoard = PatternPuzzle.generate(
    seed: 37,
    tier: PatternTier.starter,
  );

  final _boardKey = GlobalKey();
  late final AppLifecycleListener _lifecycle;
  late final _trainingTime = ActiveTrainingClock(
    elapsedMilliseconds: widget.elapsedMilliseconds,
  );
  late int _seed = widget.initialSeed;
  _Stage _stage = _Stage.setup;
  PatternTier _tier = PatternTier.starter;
  PatternRun? _run;
  PatternSession? _active;
  PatternSession? _latest;
  PatternResult? _grade;
  bool _restored = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _pause, onHide: _pause);
    _load();
  }

  @override
  void startAtOnce() {
    if (_active != null) _resume();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _trainingTime.stop();
    super.dispose();
  }

  Future<void> _write(Future<void> Function() action, {bool opening = false}) =>
      storeSession(action, opening: opening, retainForRetry: true);

  Future<void> _load() => _write(() async {
    final active = await widget.store.activePattern();
    final latest = await widget.store.latestPatternResult();
    if (!mounted) return;
    setState(() {
      _latest = latest;
      _grade = null;
      _active = active;
      _trainingTime.restore(active?.activeMs);
      _run = active?.replay();
      _restored = active != null;
      _stage = active == null ? _Stage.setup : _Stage.paused;
      if (active != null) {
        _tier = active.tier;
        _seed = active.seed;
      }
    });
  }, opening: true);

  void _practice() {
    setState(() {
      _trainingTime.restore(null);
      _run = null;
      _grade = null;
      _stage = _Stage.puzzle;
    });
    // A practice round begins with what to look for.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final board = _boardKey.currentContext;
      if (mounted && board != null) _rules(board, _practiceBoard);
    });
  }

  Future<void> _start() => _write(() async {
    final session = await widget.store.startPattern(
      seed: _seed,
      tier: _tier,
      measureActiveTime: true,
    );
    if (!mounted) return;
    setState(() {
      _restored =
          session.revision != 0 ||
          session.seed != _seed ||
          session.tier != _tier ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed;
      _seed = session.seed;
      _tier = session.tier;
      _active = session;
      _trainingTime.restore(session.activeMs);
      _run = session.replay();
      _grade = null;
      _stage = _restored ? _Stage.paused : _Stage.puzzle;
      _startPuzzleTime();
    });
  });

  void _select(int selection) {
    if (_stage != _Stage.puzzle || storageLocked || _grade != null) return;
    if (_run == null) {
      setState(() => _grade = PatternRun.grade(_practiceBoard, selection));
      FeedbackAudio.outcome(context, correct: _grade!.correct);
      return;
    }
    final active = _active!;
    final activeMs = _trainingTime.stop();
    _write(() async {
      final saved = await widget.store.savePattern(
        active,
        selection,
        activeMs: activeMs,
      );
      if (!mounted) return;
      setState(() {
        _active = saved.completedMs == null ? saved : null;
        if (saved.completedMs != null) _latest = saved;
        _grade = _run!.submit(selection);
      });
      if (_stage == _Stage.puzzle) {
        FeedbackAudio.outcome(context, correct: _grade!.correct);
      }
    });
  }

  void _startPuzzleTime() {
    if (_stage == _Stage.puzzle && _grade == null) _trainingTime.start();
  }

  void _move(_Stage stage) {
    setState(() {
      _stage = stage;
      _startPuzzleTime();
    });
  }

  Future<void> _pause() async {
    if (_stage != _Stage.puzzle) return;
    final activeMs = _trainingTime.stop();
    _restored = false;
    _move(_Stage.paused);
    final active = _active;
    if (active == null ||
        activeMs == null ||
        activeMs == active.activeMs ||
        storageLocked) {
      return;
    }
    await _write(() async {
      final saved = await widget.store.savePatternActiveTime(active, activeMs);
      if (mounted) _active = saved;
    });
  }

  void _resume() {
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _restored = false;
      _move(_Stage.puzzle);
    }
  }

  Future<void> _leave() async {
    if (_leaving || storageLocked || _stage != _Stage.puzzle) return;
    _leaving = true;
    await _pause();
    if (!mounted) return;
    _leaving = false;
    if (saveStatus == null) Navigator.pop(context);
  }

  void _advance() {
    _grade = null;
    _move(
      _run == null
          ? _Stage.setup
          : _run!.complete
          ? _Stage.result
          : _Stage.puzzle,
    );
    if (_stage == _Stage.result) {
      FeedbackAudio.play(context, FeedbackCue.complete);
    }
  }

  Future<void> _discard(AppLocalizations copy) async {
    final active = _active;
    if (active == null) return;
    final confirmed = await confirmPlay(
      context,
      title: copy.discardTitle,
      body: copy.quitBody,
      stay: MaterialLocalizations.of(context).cancelButtonLabel,
      go: copy.discardSession,
    );
    if (!confirmed || !mounted) return;
    await _write(() async {
      await widget.store.discardPattern(active);
      if (!mounted) return;
      _active = null;
      _trainingTime.restore(null);
      _run = null;
      _grade = null;
      _move(_Stage.setup);
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final locked = storageLocked;
    return PlayStages(
      skill: SkillAxis.patterns,
      canPop: !locked && (_stage != _Stage.puzzle || _active?.activeMs == null),
      onLeave: _leave,
      onPause: _stage == _Stage.puzzle && !locked ? _pause : null,
      child: switch (_stage) {
        _Stage.setup => PlaySetup(
          title: copy.patternTitle,
          rule: copy.patternIntro,
          notice: _notice(),
          locked: locked,
          startLabel: copy.patternStart,
          tutorialLabel: copy.practice,
          onStart: _start,
          onTutorial: locked ? null : _practice,
          onLastResult: _latest == null
              ? null
              : () {
                  _run = _latest!.replay();
                  _move(_Stage.result);
                },
          children: [
            TierPicker(
              values: PatternTier.values,
              selected: _tier,
              locked: locked,
              onSelected: (tier) => setState(() => _tier = tier),
            ),
            const SizedBox(height: 8),
            PlayText(copy.patternTier(_tier.rounds, _tier.attributes)),
          ],
        ),
        _Stage.puzzle => _puzzle(copy, locked),
        _Stage.paused => PlayPause(
          title: copy.patternTitle,
          message: _restored
              ? copy.patternRestored(_run!.answered)
              : copy.pauseHelp,
          notice: _notice(),
          onResume: locked ? null : _resume,
          onLeave: locked ? null : () => Navigator.maybePop(context),
          onDiscard: _active != null && !locked ? () => _discard(copy) : null,
          rules: [copy.patternIntro],
        ),
        _Stage.result => _result(copy),
      },
    );
  }

  Widget? _notice() =>
      playNotice(status: saveStatus, reload: _load, retry: retryStoredSession);

  void _rules(BuildContext context, PatternPuzzle puzzle) {
    final copy = AppLocalizations.of(context);
    showPlayNotes(
      context,
      title: copy.patternRules,
      lines: [
        copy.patternSymbolCycle,
        copy.patternCountCycle,
        if (puzzle.usesMark) copy.patternMarkCycle,
        for (final rule in puzzle.tier.operators) _rule(copy, rule),
        if (puzzle.tier == PatternTier.advanced) copy.patternNumberNote,
      ],
    );
  }

  Widget _puzzle(AppLocalizations copy, bool locked) {
    final grade = _grade;
    final run = _run;
    final puzzle = grade?.puzzle ?? run?.puzzle ?? _practiceBoard;
    final rounds = run?.tier.rounds ?? 1;
    final round = run == null ? 1 : run.answered + (grade == null ? 1 : 0);
    final names = [copy.patternSymbol, copy.patternCount, copy.patternMark];
    final ask = PlayAsk(
      copy.patternChoose,
      note: run == null ? copy.practiceNote : null,
    );
    final reason = PlayAsk(
      puzzle.columns ? copy.patternDown : copy.patternAcross,
      note: [
        for (final (index, rule) in puzzle.operators.indexed)
          copy.patternRuleLine(names[index], _rule(copy, rule)),
      ].join('\n'),
    );
    final said = grade == null
        ? null
        : grade.correct
        ? copy.patternCorrect
        : copy.patternAnswer(_letter(puzzle.answerIndex));
    final board = PlayPick(
      run: PlayTurn(round: round, can: (_) => _grade == null),
      send: locked || grade != null
          ? null
          : (action) => _select(int.parse(action)),
      count: puzzle.options.length,
      answer: puzzle.answerIndex,
      selected: grade?.selection,
      share: .56,
      maxAspect: .8,
      minAspect: .4,
      label: (index) => copy.patternOption(
        _letter(index),
        describePatternTile(copy, puzzle.options[index], puzzle.usesMark),
      ),
      content: (index, ink) => PatternGlyphs(
        tile: puzzle.options[index],
        color: ink,
        usesMark: puzzle.usesMark,
        fill: true,
      ),
      stimulus: PlayStimulus(
        aspect: 1.25,
        least: 190,
        child: PatternBoard(puzzle: puzzle, reveal: grade != null),
      ),
    );
    return PlayFrame(
      key: _boardKey,
      round: (_seed, run == null, round),
      hud: PlayHud(
        onPause: locked ? null : _pause,
        progress: run == null ? 0 : run.answered / rounds,
        figure: run == null ? copy.practice : '$round/$rounds',
        figureLabel: run == null ? null : copy.roundLabel(round, rounds),
      ),
      ask: grade == null ? ask : reason,
      asks: [ask, reason],
      minBoard: board.least(context),
      board: board,
      verdict: grade?.correct,
      said: said == null
          ? null
          : saidVerdict(context, grade!.correct, '$said ${reason.note}'),
      marks: run?.marks ?? const [],
      total: run == null ? 0 : rounds,
      hold: 1500,
      extras: Builder(
        builder: (context) => TextButton.icon(
          onPressed: () => _rules(context, puzzle),
          icon: const Icon(Icons.menu_book_rounded),
          label: Text(copy.patternRules),
        ),
      ),
      next: PlayNext(
        label: run == null
            ? copy.practiceDone
            : run.complete
            ? copy.viewResults
            : copy.next,
        auto: run != null,
        go: locked ? null : _advance,
      ),
      notice: _notice(),
    );
  }

  Widget _result(AppLocalizations copy) {
    final run = _run!;
    return PlayResult(
      title: copy.summary,
      onBack: () => Navigator.maybePop(context),
      figure: '${run.correct}/${run.tier.rounds}',
      figureLabel: '',
      marks: run.marks,
      total: run.tier.rounds,
      lines: [
        copy.patternScore(run.correct, run.tier.rounds),
        copy.colorInAppScore(run.points),
      ],
      buttons: [
        FilledButton(
          onPressed: () {
            _seed = (_seed - 1 + 95917) % PatternPuzzle.maxSeed + 1;
            _move(_Stage.setup);
          },
          child: Text(copy.repeat, textAlign: TextAlign.center),
        ),
      ],
    );
  }

  String _letter(int index) => String.fromCharCode(65 + index);

  String _rule(AppLocalizations copy, PatternOperator rule) => switch (rule) {
    PatternOperator.same => copy.patternSame,
    PatternOperator.forward => copy.patternForward,
    PatternOperator.backward => copy.patternBackward,
    PatternOperator.add => copy.patternAdd,
    PatternOperator.subtract => copy.patternSubtract,
  };
}
