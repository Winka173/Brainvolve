import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../core/design/motion.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/game_definition.dart';
import '../framework/play/play.dart';
import '../framework/session_storage_state.dart';
import '../framework/tier_picker.dart';
import 'mental_rotation_board.dart';
import 'mental_rotation_rules.dart';
import 'mental_rotation_session.dart';

enum _Stage { setup, puzzle, paused, result }

class MentalRotationScreen extends StatefulWidget {
  const MentalRotationScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.elapsedMilliseconds,
  });

  final int initialSeed;
  final RotationSessionStore store;
  final int Function()? elapsedMilliseconds;

  @override
  State<MentalRotationScreen> createState() => _MentalRotationScreenState();
}

class _MentalRotationScreenState
    extends SessionStorageState<MentalRotationScreen, RotationSessionConflict> {
  static final _example = RotationPuzzle.generate(
    seed: 73,
    tier: RotationTier.starter,
  );

  late int _seed = widget.initialSeed;
  late final AppLifecycleListener _lifecycle;
  late final _trainingTime = ActiveTrainingClock(
    elapsedMilliseconds: widget.elapsedMilliseconds,
  );
  _Stage _stage = _Stage.setup;
  RotationTier _tier = RotationTier.starter;
  RotationRun? _run;
  RotationResult? _grade;
  bool _confirming = false;
  bool _temporary = false;
  bool _restored = false;
  RotationSession? _session;
  RotationSession? _lastResult;
  ({int choice, int? activeMs})? _pendingSelection;

  bool get _inProgress => _stage == _Stage.puzzle || _stage == _Stage.paused;
  bool get _practice => _run == null;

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
    final active = await widget.store.activeRotation();
    final latest = await widget.store.latestRotationResult();
    if (!mounted) return;
    setState(() {
      _session = null;
      _lastResult = latest;
      _pendingSelection = null;
      _temporary = false;
      if (active == null) {
        _stage = _Stage.setup;
      } else {
        _restore(active);
      }
    });
  }, opening: true);

  @override
  void onStorageUnavailable() {
    _session = null;
    _pendingSelection = null;
    _stage = _Stage.setup;
  }

  void _apply(RotationSession session) {
    _session = session;
    _trainingTime.restore(session.activeMs);
    _seed = session.seed;
    _tier = session.tier;
    _run = session.replay();
    if (session.completedMs != null) _lastResult = session;
  }

  void _restore(RotationSession session) {
    _apply(session);
    _grade = null;
    _restored = true;
    _stage = _Stage.paused;
  }

  Future<void> _start({bool practice = false, bool freshSeed = false}) async {
    final seed = freshSeed
        ? (_seed - 1 + 104729) % RotationPuzzle.maxSeed + 1
        : _seed;
    if (practice || _temporary) {
      _trainingTime.restore(null);
      setState(() {
        _session = null;
        _seed = seed;
        _run = practice ? null : RotationRun(seed: seed, tier: _tier);
        _grade = null;
        _restored = false;
        _stage = _Stage.puzzle;
      });
      return;
    }
    await storeSession(() async {
      final session = await widget.store.startRotation(
        seed: seed,
        tier: _tier,
        measureActiveTime: true,
      );
      if (!mounted) return;
      setState(() {
        if (session.revision != 0 ||
            session.seed != seed ||
            session.tier != _tier ||
            WidgetsBinding.instance.lifecycleState !=
                AppLifecycleState.resumed) {
          _restore(session);
        } else {
          _apply(session);
          _grade = null;
          _restored = false;
          _showPuzzle();
        }
      });
    });
  }

  void _choose(int index) {
    if (_grade != null ||
        _stage != _Stage.puzzle ||
        storageLocked ||
        _pendingSelection != null) {
      return;
    }
    if (_session != null) {
      _pendingSelection = (choice: index, activeMs: _trainingTime.stop());
      _saveSelection();
      return;
    }
    setState(
      () => _grade = _run?.submit(index) ?? RotationRun.grade(_example, index),
    );
    FeedbackAudio.outcome(context, correct: _grade!.correct);
  }

  Future<void> _saveSelection() => storeSession(() async {
    final pending = _pendingSelection!;
    final saved = await widget.store.saveRotation(
      _session!,
      pending.choice,
      activeMs: pending.activeMs,
    );
    if (!mounted) return;
    setState(() {
      _session = saved;
      _pendingSelection = null;
      _grade = _run!.submit(pending.choice);
      if (saved.completedMs != null) _lastResult = saved;
    });
    if (_stage == _Stage.puzzle) {
      FeedbackAudio.outcome(context, correct: _grade!.correct);
    }
  });

  void _next() {
    final done = !_practice && _run!.complete;
    setState(() {
      _grade = null;
      if (_practice) {
        _stage = _Stage.setup;
      } else if (done) {
        _stage = _Stage.result;
      } else {
        _showPuzzle();
      }
    });
    if (done) FeedbackAudio.play(context, FeedbackCue.complete);
  }

  void _showPuzzle() {
    _stage = _Stage.puzzle;
    if (_grade == null && _pendingSelection == null) _trainingTime.start();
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
        _pendingSelection != null) {
      return;
    }
    await storeSession(() async {
      final saved = await widget.store.saveRotationActiveTime(
        session,
        activeMs,
      );
      if (mounted) _session = saved;
    }, retainForRetry: true);
  }

  void _resume() {
    if (storageLocked ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    setState(() {
      _restored = false;
      _showPuzzle();
    });
  }

  Future<void> _confirmLeave(AppLocalizations copy) async {
    if (!_inProgress || _confirming || storageBusy) return;
    _confirming = true;
    final wasPaused = _stage == _Stage.paused;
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
    } else if (!wasPaused &&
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
      await widget.store.discardRotation(session);
      if (!mounted) return;
      setState(() {
        _session = null;
        _trainingTime.restore(null);
        _pendingSelection = null;
        _stage = _Stage.setup;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return PlayStages(
      skill: SkillAxis.spatial,
      canPop:
          !storageLocked &&
          (!_inProgress ||
              (_session != null &&
                  (_stage == _Stage.paused || _session!.activeMs == null))),
      onLeave: () => _confirmLeave(copy),
      onPause: _stage == _Stage.puzzle ? _pause : null,
      child: switch (_stage) {
        _Stage.setup => _setup(copy),
        _Stage.puzzle => _board(copy),
        _Stage.paused => PlayPause(
          title: copy.rotationTitle,
          message: _restored
              ? copy.rotationRestored(_run!.answered)
              : copy.pauseHelp,
          notice: _notice(copy),
          onResume: storageLocked ? null : _resume,
          onLeave: storageLocked ? null : () => Navigator.maybePop(context),
          onDiscard:
              _session != null &&
                  _session!.completedMs == null &&
                  !storageLocked
              ? () => _discard(copy)
              : null,
          rules: [copy.rotationIntro],
        ),
        _Stage.result => _result(copy),
      },
    );
  }

  Widget? _notice(AppLocalizations copy) => playNotice(
    status: saveStatus,
    busy: storageBusy,
    reload: _load,
    retry: _pendingSelection != null
        ? _saveSelection
        : _stage == _Stage.paused
        ? retryStoredSession
        : null,
    retryLabel: _pendingSelection != null ? copy.retrySaveAnswer : null,
  );

  Widget _setup(AppLocalizations copy) {
    final temporary = saveStatus == SessionSaveStatus.unavailable || _temporary;
    return PlaySetup(
      title: copy.rotationTitle,
      rule: copy.rotationIntro,
      notice: _notice(copy),
      locked: storageLocked,
      temporary: temporary,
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
        TierPicker(
          values: RotationTier.values,
          selected: _tier,
          locked: storageLocked,
          onSelected: (tier) => setState(() => _tier = tier),
        ),
        const SizedBox(height: 8),
        PlayText(copy.rotationDifficulty(_tier.rounds, _tier.cells)),
      ],
    );
  }

  Widget _board(AppLocalizations copy) {
    final grade = _grade;
    final puzzle = grade?.puzzle ?? _run?.puzzle ?? _example;
    final options = puzzle.options;
    final units = math.max(puzzle.reference.width, puzzle.reference.height);
    final rounds = _practice ? 1 : _run!.tier.rounds;
    final round = _practice ? 1 : _run!.answered + (grade == null ? 1 : 0);
    final turn = puzzle.turns == 3 ? -1 : puzzle.turns;
    final turned = copy.rotationTurned(
      turn.abs() * 90,
      turn < 0 ? copy.rotationCounterclockwise : copy.rotationClockwise,
    );
    final answer = copy.rotationWrong(_letter(puzzle.answerIndex));
    final open = grade == null && !storageLocked && _pendingSelection == null;
    final ask = PlayAsk(copy.rotationChoose);
    final board = PlayPick(
      run: PlayTurn(round: round, can: (_) => _grade == null),
      send: open ? (action) => _choose(int.parse(action)) : null,
      count: options.length,
      answer: puzzle.answerIndex,
      selected: grade?.selection,
      label: (index) =>
          '${copy.rotationOption(_letter(index))}. '
          '${describeRotationShape(copy, options[index])}',
      content: (index, ink) => RotationDiagram(
        shape: options[index],
        columns: options.map((shape) => shape.width).reduce(math.max),
        rows: options.map((shape) => shape.height).reduce(math.max),
        color: ink,
      ),
      stimulus: PlayStimulus(
        aspect: 1.7,
        label: grade == null
            ? '${copy.rotationReference}. '
                  '${describeRotationShape(copy, puzzle.reference)}'
            : '$turned. '
                  '${describeRotationShape(copy, options[puzzle.answerIndex])}',
        child: _Reference(
          puzzle: puzzle,
          units: units,
          turn: grade == null ? 0 : turn,
        ),
      ),
    );
    return PlayFrame(
      round: (_seed, _practice, round),
      hud: PlayHud(
        onPause: _pause,
        progress: _practice ? 0 : _run!.answered / rounds,
        figure: _practice ? copy.practice : '$round/$rounds',
        figureLabel: _practice ? null : copy.roundLabel(round, rounds),
      ),
      ask: grade == null
          ? ask
          : PlayAsk(turned, note: grade.correct ? copy.rotationCorrect : null),
      asks: [
        ask,
        PlayAsk(turned, note: copy.rotationCorrect),
      ],
      minBoard: board.least(context),
      board: board,
      verdict: grade?.correct,
      said: grade == null
          ? null
          : saidVerdict(
              context,
              grade.correct,
              '${grade.correct ? copy.rotationCorrect : answer} $turned',
            ),
      marks: _practice ? const [] : _run!.marks,
      total: _practice ? 0 : rounds,
      hold: 1500,
      next: PlayNext(
        label: _practice
            ? copy.practiceDone
            : _run!.complete
            ? copy.viewResults
            : copy.next,
        auto: !_practice,
        go: _next,
      ),
      notice: _notice(copy),
    );
  }

  String _letter(int index) => String.fromCharCode(65 + index);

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
        copy.rotationScore(run.correct, run.tier.rounds),
        copy.colorInAppScore(run.points),
        if (_temporary) copy.sessionOnlyResult,
      ],
      buttons: [
        FilledButton(
          onPressed: storageLocked ? null : () => _start(freshSeed: true),
          child: Text(copy.playAnotherSession, textAlign: TextAlign.center),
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

/// The shape to match. Once the round is judged it turns by [turn] quarters
/// into the right answer.
class _Reference extends StatelessWidget {
  const _Reference({
    required this.puzzle,
    required this.units,
    required this.turn,
  });

  final RotationPuzzle puzzle;
  final int units, turn;

  @override
  Widget build(BuildContext context) {
    final ink = PlayTheme.of(context).ink;
    if (turn != 0 && Motion.still(context)) {
      return RotationDiagram(
        shape: puzzle.options[puzzle.answerIndex],
        columns: units,
        rows: units,
        color: ink,
      );
    }
    final figure = RotationDiagram(
      shape: puzzle.reference,
      columns: units,
      rows: units,
      color: ink,
    );
    if (turn == 0) return figure;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: turn * math.pi / 2),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeInOutCubic,
      builder: (context, angle, child) =>
          Transform.rotate(angle: angle, child: child),
      child: figure,
    );
  }
}
