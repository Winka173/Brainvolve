import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/game_definition.dart';
import '../framework/play/play.dart';
import '../framework/session_storage_state.dart';
import '../framework/tier_picker.dart';
import 'color_conflict_board.dart';
import 'color_conflict_rules.dart';
import 'color_conflict_session.dart';

enum _Stage { setup, example, prompt, pause, result }

typedef _PendingResponse = ({
  ColorInk? choice,
  Duration? elapsed,
  bool timingEligible,
  int? activeMs,
});

class ColorConflictScreen extends StatefulWidget {
  const ColorConflictScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.now,
    this.initialTimed = false,
  });

  final int initialSeed;
  final ColorSessionStore store;
  final Duration Function()? now;

  /// Starts setup on the timed pace, as Time Attack does.
  final bool initialTimed;

  @override
  State<ColorConflictScreen> createState() => _ColorConflictScreenState();
}

class _ColorConflictScreenState
    extends SessionStorageState<ColorConflictScreen, ColorSessionConflict> {
  static const _examples = <ColorPrompt>[
    (rule: ColorConflictRule.ink, word: ColorInk.blue, ink: ColorInk.red),
    (rule: ColorConflictRule.word, word: ColorInk.green, ink: ColorInk.blue),
  ];

  late int _seed = widget.initialSeed;
  late final AppLifecycleListener _lifecycle;
  late final ColorConflictClock _clock;
  late final ActiveTrainingClock _trainingTime;
  Timer? _deadline;
  ColorConflictTier _tier = ColorConflictTier.starter;
  late bool _timed = widget.initialTimed;
  bool _shapeCue = false;
  bool _answerVisible = false;
  bool _timingEligible = true;
  bool _confirming = false;
  bool _temporary = false;
  bool _restored = false;
  int _exposure = 0;
  int _exampleIndex = 0;
  _Stage _stage = _Stage.setup;
  _Stage _pausedFrom = _Stage.prompt;
  ColorConflictRun? _run;
  ColorRoundResult? _feedback;
  ColorSession? _session;
  ColorSession? _lastResult;
  _PendingResponse? _pending;

  bool get _inProgress => switch (_stage) {
    _Stage.example || _Stage.prompt || _Stage.pause => true,
    _Stage.setup || _Stage.result => false,
  };
  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    final stopwatch = Stopwatch()..start();
    final now = widget.now ?? () => stopwatch.elapsed;
    _clock = ColorConflictClock(now);
    _trainingTime = ActiveTrainingClock(
      elapsedMilliseconds: () => now().inMilliseconds,
    );
    _lifecycle = AppLifecycleListener(onInactive: _pause, onHide: _pause);
    _loadCheckpoint();
  }

  @override
  void startAtOnce() {
    if (_session != null && _foreground) _beginPrompt();
  }

  @override
  void dispose() {
    _trainingTime.stop();
    _deadline?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _show(_Stage stage) {
    setState(() => _stage = stage);
  }

  void _example() {
    _session = null;
    _trainingTime.restore(null);
    _exampleIndex = 0;
    _feedback = null;
    _show(_Stage.example);
  }

  Future<void> _loadCheckpoint() => storeSession(() async {
    _stopExposure();
    _trainingTime.restore(null);
    final active = await widget.store.activeColor();
    final recent = await widget.store.latestColorResult();
    if (!mounted) return;
    _lastResult = recent;
    _temporary = false;
    _pending = null;
    if (active == null) {
      _session = null;
      _show(_Stage.setup);
    } else {
      _restore(active);
    }
  }, opening: true);

  @override
  void onStorageUnavailable() {
    _pending = null;
    _session = null;
    _trainingTime.restore(null);
    _stage = _Stage.setup;
  }

  void _apply(ColorSession session) {
    _session = session;
    _trainingTime.restore(session.activeMs);
    _seed = session.seed;
    _tier = session.tier;
    _timed = session.timed;
    _shapeCue = session.shapeCue;
    _run = session.replay();
    if (session.completedMs != null) _lastResult = session;
  }

  void _restore(ColorSession session) {
    _apply(session);
    _clock.reset();
    _feedback = null;
    // A saved prompt may already have been seen before this process started.
    _timingEligible = false;
    _restored = true;
    _pausedFrom = _Stage.prompt;
    _show(_Stage.pause);
  }

  Future<void> _start({bool nextSeed = false}) async {
    final seed = nextSeed
        ? (_seed - 1 + 104729) % ColorConflictDeck.maxSeed + 1
        : _seed;
    if (_temporary) {
      _seed = seed;
      _session = null;
      _trainingTime.restore(null);
      _run = ColorConflictRun(
        ColorConflictDeck.generate(seed: seed, tier: _tier),
        timed: _timed,
      );
      _beginPrompt();
      return;
    }
    await storeSession(() async {
      final session = await widget.store.startColor(
        seed: seed,
        tier: _tier,
        timed: _timed,
        shapeCue: _shapeCue,
        measureActiveTime: true,
      );
      if (!mounted) return;
      if (session.revision > 0 ||
          session.seed != seed ||
          session.tier != _tier ||
          session.timed != _timed ||
          session.shapeCue != _shapeCue ||
          !_foreground) {
        _restore(session);
      } else {
        _apply(session);
        _beginPrompt();
      }
    });
  }

  void _beginPrompt() {
    if (_timed) FeedbackAudio.silenceEnabledGame(context);
    _clock.reset();
    _timingEligible = true;
    _feedback = null;
    _restored = false;
    _show(_Stage.prompt);
    _exposePrompt();
  }

  void _exposePrompt() {
    final exposure = ++_exposure;
    _answerVisible = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !_foreground ||
          _stage != _Stage.prompt ||
          _exposure != exposure) {
        return;
      }
      _answerVisible = true;
      _trainingTime.start();
      if (!_timed) return;
      _clock.resume();
      _scheduleDeadline();
    });
  }

  void _scheduleDeadline() {
    _deadline = Timer(_tier.deadline - _clock.elapsed, () {
      if (_clock.elapsed < _tier.deadline) {
        _scheduleDeadline();
      } else {
        _answer(null);
      }
    });
  }

  void _stopExposure() {
    _answerVisible = false;
    _clock.pause();
    _deadline?.cancel();
  }

  void _pick(ColorInk option) {
    if (_feedback != null) return;
    if (_stage == _Stage.example) {
      final correct = option == _examples[_exampleIndex].correct;
      setState(
        () => _feedback = (
          response: option,
          correct: correct,
          timedOut: false,
          correctResponseTime: null,
        ),
      );
      FeedbackAudio.outcome(context, correct: correct);
    } else {
      _answer(option);
    }
  }

  void _answer(ColorInk? choice) {
    if (_stage != _Stage.prompt ||
        !_answerVisible ||
        _feedback != null ||
        storageLocked) {
      return;
    }
    _stopExposure();
    final elapsed = _timed ? _clock.elapsed : null;
    final activeMs = _trainingTime.stop();
    if (_session != null) {
      _pending = (
        choice: choice,
        elapsed: elapsed,
        timingEligible: _timingEligible,
        activeMs: activeMs,
      );
      _saveAnswer();
      return;
    }
    final result = _run!.submit(
      choice,
      elapsed: elapsed,
      timingEligible: _timingEligible,
    );
    setState(() => _feedback = result);
    FeedbackAudio.outcome(context, correct: result.correct);
  }

  Future<void> _saveAnswer() => storeSession(() async {
    final previous = _session!;
    final answer = _pending!;
    final saved = await widget.store.saveColor(
      previous,
      answer.choice,
      elapsed: answer.elapsed,
      timingEligible: answer.timingEligible,
      activeMs: answer.activeMs,
    );
    if (!mounted) return;
    setState(() {
      _apply(saved);
      _pending = null;
      _feedback = _run!.lastResult;
    });
    if (_stage == _Stage.prompt) {
      FeedbackAudio.outcome(context, correct: _feedback!.correct);
    }
  });

  void _next() {
    if (_feedback == null) return;
    if (_stage == _Stage.example) {
      if (_exampleIndex == _examples.length - 1) {
        _show(_Stage.setup);
      } else {
        setState(() {
          _exampleIndex++;
          _feedback = null;
        });
      }
    } else if (_stage == _Stage.prompt) {
      if (_run!.complete) {
        _show(_Stage.result);
        FeedbackAudio.play(context, FeedbackCue.complete);
      } else {
        _beginPrompt();
      }
    }
  }

  Future<void> _pause() async {
    if (_stage != _Stage.prompt && _stage != _Stage.example) return;
    _pausedFrom = _stage;
    if (_answerVisible) _timingEligible = false;
    _stopExposure();
    final activeMs = _trainingTime.stop();
    _show(_Stage.pause);
    final session = _session;
    if (session == null ||
        activeMs == null ||
        activeMs == session.activeMs ||
        _pending != null ||
        storageLocked) {
      return;
    }
    await storeSession(() async {
      final saved = await widget.store.saveColorActiveTime(session, activeMs);
      if (mounted) _session = saved;
    }, retainForRetry: true);
  }

  void _resume() {
    if (!_foreground || storageLocked) return;
    _restored = false;
    _show(_pausedFrom);
    if (_pausedFrom == _Stage.prompt && _feedback == null && _pending == null) {
      _exposePrompt();
    }
  }

  Future<void> _confirmLeave(AppLocalizations copy) async {
    if (!_inProgress || _confirming || storageBusy) return;
    _confirming = true;
    final pausedAlready = _stage == _Stage.pause;
    await _pause();
    if (!mounted) return;
    if (_session != null) {
      _confirming = false;
      if (!storageBusy && saveStatus == null) Navigator.pop(context);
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
    } else if (!pausedAlready &&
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
      await widget.store.discardColor(session);
      if (!mounted) return;
      _session = null;
      _trainingTime.restore(null);
      _pending = null;
      _show(_Stage.setup);
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return PlayStages(
      skill: SkillAxis.attention,
      canPop:
          !storageBusy &&
          (!_inProgress ||
              (_session != null &&
                  (_stage == _Stage.pause || _session!.activeMs == null))),
      onLeave: () => _confirmLeave(copy),
      onPause: _stage == _Stage.prompt || _stage == _Stage.example
          ? _pause
          : null,
      child: switch (_stage) {
        _Stage.setup => _setup(copy),
        _Stage.example => _board(copy, example: true),
        _Stage.prompt => _board(copy, example: false),
        _Stage.pause => PlayPause(
          title: copy.colorTitle,
          message: _restored
              ? copy.colorRestored(_run!.answered)
              : copy.pauseHelp,
          notice: _notice(copy),
          onResume: storageLocked ? null : _resume,
          onLeave: storageBusy ? null : () => Navigator.maybePop(context),
          onDiscard:
              _session != null &&
                  _session!.completedMs == null &&
                  !storageLocked
              ? () => _discard(copy)
              : null,
          rules: [copy.colorIntro],
        ),
        _Stage.result => _result(copy),
      },
    );
  }

  Widget? _notice(AppLocalizations copy) => playNotice(
    status: saveStatus,
    busy: storageBusy,
    reload: _loadCheckpoint,
    retry: _pending != null
        ? _saveAnswer
        : _stage == _Stage.pause
        ? retryStoredSession
        : null,
    retryLabel: _pending != null ? copy.retrySaveAnswer : null,
  );

  Widget _setup(AppLocalizations copy) {
    final temporary = saveStatus == SessionSaveStatus.unavailable || _temporary;
    return PlaySetup(
      title: copy.colorTitle,
      rule: copy.colorIntro,
      notice: _notice(copy),
      locked: storageLocked,
      temporary: temporary,
      startLabel: copy.colorStart,
      tutorialLabel: copy.colorExamples,
      onStart: () {
        if (temporary) {
          _temporary = true;
          clearStorageNotice();
        }
        _start();
      },
      onTutorial: storageLocked ? null : _example,
      onLastResult: switch (_lastResult) {
        final result? => () {
          _apply(result);
          _show(_Stage.result);
        },
        null => null,
      },
      children: [
        TierPicker(
          values: ColorConflictTier.values,
          selected: _tier,
          locked: storageLocked,
          onSelected: (tier) => setState(() => _tier = tier),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(copy.colorTimed),
          subtitle: Text(
            _timed
                ? copy.colorTimedHelp(_tier.deadlineMs / 1000)
                : copy.colorUntimedHelp,
          ),
          value: _timed,
          onChanged: storageLocked
              ? null
              : (value) => setState(() => _timed = value),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(copy.colorShapeCues),
          subtitle: Text(copy.colorShapeHelp),
          value: _shapeCue,
          onChanged: storageLocked
              ? null
              : (value) => setState(() => _shapeCue = value),
        ),
      ],
    );
  }

  Widget _board(AppLocalizations copy, {required bool example}) {
    final run = _run;
    final feedback = _feedback;
    final index = example
        ? _exampleIndex
        : run!.answered - (feedback == null ? 0 : 1);
    final total = example ? _examples.length : run!.deck.prompts.length;
    final prompt = example ? _examples[index] : run!.deck.prompts[index];
    final palette = example
        ? const [ColorInk.red, ColorInk.blue, ColorInk.green]
        : run!.deck.palette;
    final right = prompt.correct.label(copy);
    final said = feedback == null
        ? null
        : feedback.correct
        ? copy.colorCorrect
        : feedback.timedOut
        ? copy.colorTimeout(right)
        : copy.colorTryOther(right);
    return PlayFrame(
      round: (_seed, example, index),
      hud: PlayHud(
        onPause: _pause,
        progress: (index + (feedback == null ? 0 : 1)) / total,
        figure: '${index + 1}/$total',
        figureLabel: example
            ? copy.colorExampleRound(index + 1, total)
            : copy.colorRound(index + 1, total),
        time: !example && _timed && feedback == null
            ? PlayTime(
                id: (index, _exposure),
                total: _tier.deadline,
                left: _tier.deadline - _clock.elapsed,
                running: _pending == null,
              )
            : null,
      ),
      ask: PlayAsk(said ?? ColorConflictBoard.rule(copy, prompt.rule)),
      asks: [
        for (final rule in ColorConflictRule.values)
          PlayAsk(ColorConflictBoard.rule(copy, rule)),
        PlayAsk(copy.colorTryOther(right)),
      ],
      minBoard: SampleBoard.least(PlayGrid.least(palette.length), height: 130),
      board: ColorConflictBoard(
        prompt: prompt,
        palette: palette,
        shapeCue: _shapeCue,
        onAnswer: feedback == null && !storageLocked && _pending == null
            ? _pick
            : null,
        feedback: feedback,
      ),
      verdict: feedback?.correct,
      said: said,
      marks: example ? const [] : run!.marks,
      total: example ? 0 : total,
      hold: 750,
      next: PlayNext(
        label: example
            ? (index + 1 == total ? copy.done : copy.colorNextExample)
            : (index + 1 == total ? copy.colorShowResults : copy.colorNext),
        auto: !example,
        go: _next,
      ),
      notice: _notice(copy),
    );
  }

  Widget _result(AppLocalizations copy) {
    final run = _run!;
    final median = run.medianCorrect;
    final total = run.deck.prompts.length;
    return PlayResult(
      title: copy.colorResults,
      onBack: () => Navigator.maybePop(context),
      figure: '${run.correct}/$total',
      figureLabel: '',
      marks: run.marks,
      total: total,
      lines: [
        copy.colorAccuracy(run.correct, total),
        copy.colorInAppScore(run.points),
        if (_timed) ...[
          copy.colorTimeouts(run.timeouts),
          median == null
              ? copy.colorNoTime
              : copy.colorMedian(median.inMilliseconds),
        ],
        if (_temporary) copy.colorResultLocal,
      ],
      buttons: [
        FilledButton(
          onPressed: storageLocked ? null : () => _start(nextSeed: true),
          child: Text(copy.colorPlayAgain, textAlign: TextAlign.center),
        ),
        OutlinedButton(
          onPressed: storageLocked
              ? null
              : () {
                  _session = null;
                  _show(_Stage.setup);
                },
          child: Text(copy.colorSetup, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}
