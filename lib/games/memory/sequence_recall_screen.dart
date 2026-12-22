import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/game_definition.dart';
import '../framework/play/play.dart';
import '../framework/session_storage_state.dart';
import '../framework/tier_picker.dart';
import 'sequence_recall_rules.dart';
import 'sequence_recall_session.dart';

enum _Stage { setup, playing, paused, result }

class SequenceRecallScreen extends StatefulWidget {
  const SequenceRecallScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SequenceSessionStore store;

  @override
  State<SequenceRecallScreen> createState() => _SequenceRecallScreenState();
}

class _SequenceRecallScreenState
    extends SessionStorageState<SequenceRecallScreen, SequenceSessionConflict> {
  final _time = ActiveTrainingClock();
  late final AppLifecycleListener _lifecycle;
  late int _seed = widget.initialSeed;
  var _stage = _Stage.setup;
  var _tier = SequenceTier.starter;
  var _pace = SequencePace.manual;
  SequenceSession? _active;
  SequenceSession? _latest;
  SequenceRun? _run;
  Timer? _cueTimer;
  bool _leaving = false;
  bool _practice = false;

  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _pause, onHide: _pause);
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _cueTimer?.cancel();
    _time.stop();
    super.dispose();
  }

  Future<void> _write(Future<void> Function() action, {bool opening = false}) =>
      storeSession(action, opening: opening, retainForRetry: true);

  Future<void> _load() => _write(() async {
    final active = await widget.store.activeSequence();
    final latest = await widget.store.latestSequenceResult();
    if (!mounted) return;
    setState(() {
      _active = active;
      _latest = latest;
      _run = active?.replay();
      _practice = false;
      _time.restore(active?.activeMs);
      _stage = active == null ? _Stage.setup : _Stage.paused;
      if (active != null) {
        _tier = active.tier;
        _pace = active.pace;
        _seed = active.seed;
      }
    });
  }, opening: true);

  Future<void> _start() => _write(() async {
    final session = await widget.store.startSequence(
      seed: _seed,
      tier: _tier,
      pace: _pace,
    );
    if (!mounted) return;
    setState(() {
      final fresh =
          session.revision == 0 &&
          session.seed == _seed &&
          session.tier == _tier &&
          session.pace == _pace;
      _active = session;
      _run = session.replay();
      _tier = session.tier;
      _pace = session.pace;
      _seed = session.seed;
      _practice = false;
      _time.restore(session.activeMs);
      _stage = fresh && _foreground ? _Stage.playing : _Stage.paused;
    });
    _continuePlay();
  });

  void _startPractice() {
    setState(() {
      clearStorageNotice();
      _practice = true;
      _run = SequenceRun(const SequenceDeck.practice());
      _stage = _Stage.playing;
    });
  }

  void _continuePlay() {
    _cueTimer?.cancel();
    if (_stage != _Stage.playing || !_foreground) return;
    final phase = _run!.phase;
    if (phase == SequencePhase.observe || phase == SequencePhase.recall) {
      _time.start();
    }
    if (phase == SequencePhase.observe &&
        !_practice &&
        _pace == SequencePace.automatic) {
      _cueTimer = Timer(switch (_tier) {
        SequenceTier.starter => const Duration(milliseconds: 1200),
        SequenceTier.standard => const Duration(milliseconds: 950),
        SequenceTier.advanced => const Duration(milliseconds: 750),
      }, () => _act(SequenceRun.nextCue));
    }
  }

  void _act(String action) {
    if (_stage != _Stage.playing || storageLocked) return;
    if (_practice) {
      setState(() => _run!.apply(action));
      if (action == SequenceRun.submit) _submissionFeedback();
      return;
    }
    final active = _active!;
    _cueTimer?.cancel();
    final elapsed = _time.stop()!;
    _write(() async {
      final saved = await widget.store.saveSequence(
        active,
        action,
        activeMs: elapsed,
      );
      if (!mounted) return;
      setState(() {
        _run = saved.replay();
        _active = saved.completedMs == null ? saved : null;
        if (saved.completedMs != null) _latest = saved;
        if (_stage == _Stage.paused && saved.completedMs != null) {
          _stage = _Stage.playing;
        }
      });
      if (action == SequenceRun.submit && _foreground) _submissionFeedback();
      _continuePlay();
    });
  }

  void _submissionFeedback() {
    FeedbackAudio.outcome(
      context,
      correct: _run!.lastCorrect == _run!.sequence.length,
    );
  }

  Future<void> _pause() async {
    if (_stage != _Stage.playing || _run!.phase == SequencePhase.complete) {
      return;
    }
    _cueTimer?.cancel();
    final elapsed = _time.stop();
    setState(() => _stage = _Stage.paused);
    final active = _active;
    if (active == null ||
        elapsed == null ||
        elapsed == active.activeMs ||
        storageLocked) {
      return;
    }
    await _write(() async {
      final saved = await widget.store.saveSequenceActiveTime(active, elapsed);
      if (mounted) _active = saved;
    });
  }

  void _resume() {
    if (!_foreground) return;
    setState(() => _stage = _Stage.playing);
    _continuePlay();
  }

  bool get _roundInProgress =>
      _stage == _Stage.playing && _run!.phase != SequencePhase.complete;

  Future<void> _leave(AppLocalizations copy) async {
    if (_leaving || storageLocked || !_roundInProgress) return;
    setState(() => _leaving = true);
    await _pause();
    if (!mounted) return;
    if (saveStatus != null) {
      setState(() => _leaving = false);
      return;
    }
    final confirmed = await confirmPlay(
      context,
      title: copy.quitTitle,
      body: _practice ? copy.leaveRoundBody : copy.leaveSavedBody,
      stay: copy.leaveGameStay,
      go: copy.quit,
    );
    if (!mounted) return;
    setState(() => _leaving = false);
    if (confirmed) {
      Navigator.pop(context);
    } else {
      _resume();
    }
  }

  void _setupAgain() {
    setState(() {
      _run = null;
      _practice = false;
      _time.restore(null);
      _stage = _Stage.setup;
    });
  }

  Future<void> _discard(AppLocalizations copy) async {
    final active = _active;
    if (active == null) {
      _setupAgain();
      return;
    }
    final confirm = await confirmPlay(
      context,
      title: copy.discardTitle,
      body: copy.quitBody,
      stay: MaterialLocalizations.of(context).cancelButtonLabel,
      go: copy.discardSession,
    );
    if (!confirm || !mounted) return;
    await _write(() async {
      await widget.store.discardSequence(active);
      if (!mounted) return;
      _active = null;
      _setupAgain();
    });
  }

  void _next() {
    if (_practice) {
      _setupAgain();
    } else if (_run!.phase == SequencePhase.complete) {
      setState(() => _stage = _Stage.result);
      FeedbackAudio.play(context, FeedbackCue.complete);
    } else {
      _act(SequenceRun.nextRound);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final locked = storageLocked;
    return PlayStages(
      skill: SkillAxis.memory,
      canPop: !locked && !_leaving && !_roundInProgress,
      onLeave: () => _leave(copy),
      onPause: _roundInProgress && !locked ? _pause : null,
      child: switch (_stage) {
        _Stage.setup => _setup(copy, locked),
        _Stage.playing => _board(copy, locked),
        _Stage.paused => PlayPause(
          title: copy.sequenceTitle,
          message: _practice
              ? copy.practice
              : copy.sequenceRound(
                  _run!.round + 1,
                  _run!.deck.sequences.length,
                ),
          notice: _notice(),
          onResume: locked ? null : _resume,
          onLeave: locked ? null : () => Navigator.maybePop(context),
          onDiscard: locked ? null : () => _discard(copy),
          discardLabel: _practice ? copy.practiceDone : null,
          rules: [copy.sequenceIntro],
        ),
        _Stage.result => _result(copy),
      },
    );
  }

  Widget? _notice() =>
      playNotice(status: saveStatus, reload: _load, retry: retryStoredSession);

  String _tierLabel(AppLocalizations copy, SequenceTier tier) => switch (tier) {
    SequenceTier.starter => copy.starter,
    SequenceTier.standard => copy.standard,
    SequenceTier.advanced => copy.advanced,
  };

  Widget _setup(AppLocalizations copy, bool locked) {
    final previous = _latest;
    final suggested = previous == null || previous.pace != _pace
        ? null
        : _suggestTier(previous);
    return PlaySetup(
      title: copy.sequenceTitle,
      rule: copy.sequenceIntro,
      notice: _notice(),
      locked: locked,
      onStart: _start,
      onTutorial: !locked || saveStatus == SessionSaveStatus.unavailable
          ? _startPractice
          : null,
      onLastResult: previous == null
          ? null
          : () => setState(() {
              _run = previous.replay();
              _stage = _Stage.result;
            }),
      children: [
        TierPicker(
          values: SequenceTier.values,
          selected: _tier,
          locked: locked,
          onSelected: (tier) => setState(() => _tier = tier),
        ),
        const SizedBox(height: 8),
        PlayText(copy.sequenceTier(_tier.rounds, _tier.alphabet)),
        if (suggested != null && suggested != _tier)
          Center(
            child: TextButton(
              onPressed: locked
                  ? null
                  : () => setState(() => _tier = suggested),
              child: Text(
                copy.sequenceSuggested(_tierLabel(copy, suggested)),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text(
          copy.sequencePace,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final pace in SequencePace.values)
              ChoiceChip(
                selected: _pace == pace,
                label: Text(
                  pace == SequencePace.manual
                      ? copy.sequenceManual
                      : copy.sequenceAutomatic,
                ),
                onSelected: locked ? null : (_) => setState(() => _pace = pace),
              ),
          ],
        ),
      ],
    );
  }

  SequenceTier? _suggestTier(SequenceSession previous) {
    final points = previous.replay().points;
    final index = previous.tier.index;
    if (points >= 90 && index < SequenceTier.values.length - 1) {
      return SequenceTier.values[index + 1];
    }
    if (points <= 50 && index > 0) return SequenceTier.values[index - 1];
    return null;
  }

  bool _can(String action) => switch (_run!.phase) {
    SequencePhase.recall => switch (action) {
      SequenceRun.undo =>
        _run!.answer.isNotEmpty && (_active?.allowsUndo ?? true),
      SequenceRun.submit => _run!.answer.length == _run!.sequence.length,
      _ => _run!.answer.length < _run!.sequence.length,
    },
    SequencePhase.observe => action == SequenceRun.nextCue,
    _ => action == SequenceRun.nextRound,
  };

  Widget _board(AppLocalizations copy, bool locked) {
    final run = _run!;
    final total = run.sequence.length;
    final rounds = run.deck.sequences.length;
    final observing = run.phase == SequencePhase.observe;
    final recalling = run.phase == SequencePhase.recall;
    final judged = !observing && !recalling;
    final manual = _practice || _pace == SequencePace.manual;
    SequenceRow row(List<int> digits, {bool marked = false}) => SequenceRow(
      length: total,
      direction: TextDirection.ltr,
      next: recalling,
      items: [
        for (final (i, digit) in digits.indexed)
          (
            content: (ink) => PieceText('$digit', color: ink, size: 40),
            label: copy.sequenceCue(digit, i + 1, total),
            face: null,
            look: marked ? placeLook(digit == run.sequence[i]) : PieceLook.idle,
          ),
      ],
    );
    PlayAsk watch(int index) => PlayAsk(
      copy.sequenceObserve,
      note: copy.sequenceCuePosition(index + 1, total),
    );
    PlayAsk enter(int count) => PlayAsk(
      copy.sequenceRecall,
      note: copy.sequenceRecallHelp(total),
      line: copy.sequenceEntered(count, total),
    );
    final grade = copy.sequenceCorrect(run.lastCorrect, total);
    final send = locked ? null : _act;
    return PlayFrame(
      round: (_active?.seed ?? _seed, _practice, run.round),
      hud: PlayHud(
        onPause: locked || run.phase == SequencePhase.complete ? null : _pause,
        progress: run.marks.length / rounds,
        figure: _practice ? copy.practice : '${run.round + 1}/$rounds',
        figureLabel: _practice
            ? null
            : copy.sequenceRound(run.round + 1, rounds),
      ),
      ask: observing
          ? watch(run.cueIndex)
          : recalling
          ? enter(run.answer.length)
          : PlayAsk(grade),
      asks: [watch(0), enter(0)],
      minBoard: SequenceStage.least,
      board: judged
          ? SequenceReview([
              (copy.sequenceExpected, row(run.sequence)),
              (copy.addAnswer, row(run.answer, marked: true)),
            ])
          : SequenceStage(
              places: observing
                  ? SequenceRow(
                      length: total,
                      direction: TextDirection.ltr,
                      next: true,
                      items: List.filled(run.cueIndex, null),
                    )
                  : row(run.answer),
              child: observing
                  ? CueArrival(
                      id: (run.round, run.cueIndex),
                      child: SequenceCue(
                        shown: true,
                        label: copy.sequenceCue(
                          run.currentCue,
                          run.cueIndex + 1,
                          total,
                        ),
                        child: PieceText(
                          '${run.currentCue}',
                          color: PlayTone.onFace,
                          size: 130,
                        ),
                      ),
                    )
                  : _pad(run, send),
            ),
      verdict: judged ? run.lastCorrect == total : null,
      said: judged
          ? saidVerdict(context, run.lastCorrect == total, grade)
          : null,
      marks: _practice ? const [] : run.marks,
      total: _practice ? 0 : rounds,
      hold: 1500,
      action: observing
          ? Visibility.maintain(
              visible: manual,
              child: FilledButton(
                autofocus: true,
                onPressed: locked || !manual
                    ? null
                    : () => _act(SequenceRun.nextCue),
                child: Text(
                  run.cueIndex + 1 == total
                      ? copy.sequenceRecall
                      : copy.sequenceNextCue,
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : FilledButton(
              onPressed: !locked && _can(SequenceRun.submit)
                  ? () => _act(SequenceRun.submit)
                  : null,
              child: Text(copy.check),
            ),
      extras: Visibility.maintain(
        visible: recalling,
        child: TextButton(
          onPressed: !locked && _can(SequenceRun.undo)
              ? () => _act(SequenceRun.undo)
              : null,
          child: Text(copy.sequenceUndo),
        ),
      ),
      next: PlayNext(
        label: _practice
            ? copy.practiceDone
            : run.phase == SequencePhase.complete
            ? copy.viewResults
            : copy.sequenceNextRound,
        auto: !_practice,
        go: locked ? null : _next,
      ),
      notice: _notice(),
    );
  }

  Widget _pad(SequenceRun run, ValueChanged<String>? send) => CallbackShortcuts(
    bindings: {
      if (send != null && _can('1'))
        for (var digit = 1; digit <= run.deck.alphabet; digit++)
          for (final key in [
            LogicalKeyboardKey.digit0,
            LogicalKeyboardKey.numpad0,
          ])
            SingleActivator(LogicalKeyboardKey(key.keyId + digit)): () =>
                send('$digit'),
      if (send != null && _can(SequenceRun.undo))
        const SingleActivator(LogicalKeyboardKey.backspace): () =>
            send(SequenceRun.undo),
    },
    child: Focus(
      autofocus: true,
      child: SequencePad(
        run: PlayTurn(round: run.round, can: _can),
        send: send,
        count: run.deck.alphabet,
        enabled: run.answer.length < run.sequence.length,
        first: 1,
        label: (index) => '${index + 1}',
        content: (index, ink) =>
            PieceText('${index + 1}', color: ink, size: 44),
      ),
    ),
  );

  Widget _result(AppLocalizations copy) {
    final run = _run!;
    final rounds = run.deck.sequences.length;
    return PlayResult(
      title: copy.sequenceResult,
      onBack: () => Navigator.maybePop(context),
      figure: '${run.perfectRounds}/$rounds',
      figureLabel: '',
      marks: run.marks,
      total: rounds,
      lines: [
        copy.sequencePerfect(run.perfectRounds, rounds),
        copy.colorInAppScore(run.points),
      ],
      buttons: [
        FilledButton(
          onPressed: () {
            _seed = _seed % SequenceDeck.maxSeed + 1;
            _setupAgain();
          },
          child: Text(copy.sequenceNew, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}
