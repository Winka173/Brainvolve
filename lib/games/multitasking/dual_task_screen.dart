import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/game_definition.dart';
import '../framework/play/play.dart';
import '../framework/session_storage_state.dart';
import '../framework/tier_picker.dart';
import 'dual_task_panels.dart';
import 'dual_task_rules.dart';
import 'dual_task_session.dart';

enum _Stage { setup, active, paused, result }

class DualTaskScreen extends StatefulWidget {
  const DualTaskScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.nowMs,
    this.initialTimed = false,
  });

  final int initialSeed;
  final DualSessionStore store;
  final int Function()? nowMs;

  /// Starts setup on the timed pace, as Time Attack does.
  final bool initialTimed;

  @override
  State<DualTaskScreen> createState() => _DualTaskScreenState();
}

class _DualTaskScreenState
    extends SessionStorageState<DualTaskScreen, DualSessionConflict> {
  final _clock = Stopwatch()..start();
  late final _trainingTime = ActiveTrainingClock(elapsedMilliseconds: _now);
  final _visible = <DualChannel>{};
  late final AppLifecycleListener _lifecycle;
  late int _seed = widget.initialSeed;
  _Stage _stage = _Stage.setup;
  DualTier _tier = DualTier.starter;
  late bool _timed = widget.initialTimed;
  bool _practice = false;
  bool _restored = false;
  DualSession? _session;
  DualSession? _latest;
  DualRun? _run;
  DualTrial? _trial;
  DualGrade? _grade;
  Timer? _timer;
  int? _started;
  int _spent = 0;
  bool _leaving = false;

  int _now() => widget.nowMs?.call() ?? _clock.elapsedMilliseconds;
  int get _elapsed => _spent + (_started == null ? 0 : _now() - _started!);
  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _pause, onHide: _pause);
    _load();
  }

  @override
  void startAtOnce() {
    if (_session != null && _foreground) _beginPair();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _trainingTime.stop();
    _lifecycle.dispose();
    _clock.stop();
    super.dispose();
  }

  Future<void> _write(Future<void> Function() action, {bool opening = false}) =>
      storeSession(action, opening: opening, retainForRetry: true);

  Future<void> _load() => _write(() async {
    final active = await widget.store.activeDual();
    final latest = await widget.store.latestDualResult();
    if (!mounted) return;
    setState(() {
      _latest = latest;
      if (active != null) {
        _restore(active);
      } else {
        _reset();
        _trainingTime.restore(null);
        _session = null;
        _run = null;
        _stage = _Stage.setup;
      }
    });
  }, opening: true);

  void _reset() {
    _freeze();
    _spent = 0;
    _grade = null;
    _trial = null;
    _visible.clear();
  }

  void _restore(DualSession session) {
    _reset();
    _trainingTime.restore(session.activeMs);
    _session = session;
    _run = session.replay();
    _seed = session.seed;
    _tier = session.tier;
    _timed = session.timed;
    _practice = false;
    _restored = true;
    _stage = _Stage.paused;
  }

  void _startPractice() {
    _trainingTime.restore(null);
    _practice = true;
    _run = DualRun(seed: 42, tier: DualTier.starter, timed: false);
    _beginPair();
  }

  Future<void> _start() => _write(() async {
    final session = await widget.store.startDual(
      seed: _seed,
      tier: _tier,
      timed: _timed,
      measureActiveTime: true,
    );
    if (!mounted) return;
    final same =
        session.seed == _seed &&
        session.tier == _tier &&
        session.timed == _timed;
    setState(() => _restore(session));
    if (same && session.revision == 0 && _foreground) _beginPair();
  });

  void _beginPair({bool recovered = false}) {
    final run = _run!;
    final trial = DualTrial(run.cue, run.tier, timed: run.timed);
    if (recovered) trial.interrupt();
    if (trial.timed) FeedbackAudio.silenceEnabledGame(context);
    setState(() {
      _reset();
      _restored = false;
      _stage = _Stage.active;
      _trial = trial;
      _visible.add(trial.cue.lead);
      if (!trial.timed) _visible.add(trial.cue.lead.other);
    });
    _registerVisible(trial);
  }

  void _registerVisible(DualTrial trial) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !_foreground ||
          _stage != _Stage.active ||
          _trial != trial ||
          _grade != null) {
        return;
      }
      _started ??= _now();
      _trainingTime.start();
      final present = _visible
          .where((channel) => !trial.isPresented(channel))
          .toList();
      if (present.isNotEmpty) {
        setState(() {
          for (final channel in present) {
            trial.present(channel, _elapsed);
          }
        });
      }
      _refresh(trial);
    });
  }

  void _refresh(DualTrial trial) {
    _timer?.cancel();
    if (_stage != _Stage.active || _trial != trial || _grade != null) return;
    final elapsed = _elapsed;
    final other = trial.cue.lead.other;
    setState(() => trial.expire(elapsed));
    if (trial.result case final result?) {
      _freeze();
      final activeMs = _trainingTime.stop();
      if (_practice) {
        setState(() => _grade = DualRun.grade(trial.cue, result));
        _playPairFeedback();
      } else {
        _savePair(result, activeMs);
      }
      return;
    }

    if (!_visible.contains(other) && elapsed >= trial.cue.leadMs) {
      setState(() => _visible.add(other));
      _registerVisible(trial);
    }
    if (!trial.timed) return;
    final schedule = [
      if (!_visible.contains(other)) trial.cue.leadMs,
      for (final channel in DualChannel.values) ?trial.deadline(channel),
    ];
    if (schedule.isNotEmpty) {
      final wait = math.max(0, schedule.reduce(math.min) - _elapsed);
      _timer = Timer(Duration(milliseconds: wait), () => _refresh(trial));
    }
  }

  void _answer(DualChannel channel, int choice) {
    final trial = _trial;
    if (!_foreground ||
        _stage != _Stage.active ||
        storageLocked ||
        trial == null ||
        _grade != null) {
      return;
    }
    trial.respond(channel, choice, _elapsed);
    _refresh(trial);
  }

  Future<void> _savePair(DualResult result, int? activeMs) {
    final session = _session!;
    return _write(() async {
      final saved = await widget.store.saveDual(
        session,
        result,
        activeMs: activeMs,
      );
      if (!mounted) return;
      setState(() {
        _session = saved.completedMs == null ? saved : null;
        if (saved.completedMs != null) _latest = saved;
        _grade = _run!.record(result);
      });
      if (_stage == _Stage.active) _playPairFeedback();
    });
  }

  void _playPairFeedback() => FeedbackAudio.outcome(
    context,
    correct: _grade!.spatial && _grade!.number,
  );

  void _freeze() {
    _spent = _elapsed;
    _started = null;
    _timer?.cancel();
  }

  Future<void> _pause() async {
    if (_stage != _Stage.active) return;
    _freeze();
    final activeMs = _trainingTime.stop();
    _trial?.interrupt();
    setState(() => _stage = _Stage.paused);
    final session = _session;
    if (session == null ||
        activeMs == null ||
        activeMs == session.activeMs ||
        storageLocked) {
      return;
    }
    await _write(() async {
      final saved = await widget.store.saveDualActiveTime(session, activeMs);
      if (mounted) _session = saved;
    });
  }

  void _resume() {
    if (!_foreground || storageLocked) return;
    final trial = _trial;
    if (trial == null) {
      _beginPair(recovered: _restored);
      return;
    }
    setState(() => _stage = _Stage.active);
    if (_grade == null) _registerVisible(trial);
  }

  Future<void> _leave() async {
    if (_leaving || storageLocked || _stage != _Stage.active) return;
    _leaving = true;
    await _pause();
    if (!mounted) return;
    _leaving = false;
    if (saveStatus == null) Navigator.pop(context);
  }

  void _advance() {
    if (!_practice && !_run!.complete) {
      _beginPair();
      return;
    }
    setState(() {
      _stage = _practice ? _Stage.setup : _Stage.result;
      _reset();
    });
    if (_stage == _Stage.result) {
      FeedbackAudio.play(context, FeedbackCue.complete);
    }
  }

  Future<void> _discard(AppLocalizations copy) async {
    final session = _session;
    if (session == null) return;
    final confirmed = await confirmPlay(
      context,
      title: copy.discardTitle,
      body: copy.quitBody,
      stay: MaterialLocalizations.of(context).cancelButtonLabel,
      go: copy.discardSession,
    );
    if (!confirmed || !mounted) return;
    await _write(() async {
      await widget.store.discardDual(session);
      if (!mounted) return;
      setState(() {
        _reset();
        _trainingTime.restore(null);
        _session = null;
        _run = null;
        _stage = _Stage.setup;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return PlayStages(
      skill: SkillAxis.multitasking,
      canPop:
          !storageLocked &&
          (_stage != _Stage.active || _session?.activeMs == null),
      onLeave: _leave,
      onPause: _stage == _Stage.active && !storageLocked ? _pause : null,
      child: switch (_stage) {
        _Stage.setup => _setup(copy),
        _Stage.active => _active(copy),
        _Stage.paused => PlayPause(
          title: copy.dualTitle,
          message: _restored
              ? copy.dualRestored(_run!.answered)
              : copy.pauseHelp,
          notice: _notice(),
          onResume: storageLocked ? null : _resume,
          onLeave: storageLocked ? null : () => Navigator.maybePop(context),
          onDiscard: _session != null && !storageLocked
              ? () => _discard(copy)
              : null,
          rules: [copy.dualIntro, copy.dualSpatialHelp, copy.dualNumberHelp],
        ),
        _Stage.result => _result(copy),
      },
    );
  }

  Widget? _notice() =>
      playNotice(status: saveStatus, reload: _load, retry: retryStoredSession);

  Widget _setup(AppLocalizations copy) => PlaySetup(
    title: copy.dualTitle,
    rule: copy.dualIntro,
    notice: _notice(),
    locked: storageLocked,
    startLabel: copy.dualStart,
    tutorialLabel: copy.practice,
    onStart: _start,
    onTutorial: storageLocked ? null : _startPractice,
    onLastResult: _latest == null
        ? null
        : () => setState(() {
            _run = _latest!.replay();
            _stage = _Stage.result;
          }),
    children: [
      PlayText('${copy.dualSpatialHelp} ${copy.dualNumberHelp}'),
      const SizedBox(height: 16),
      TierPicker(
        values: DualTier.values,
        selected: _tier,
        locked: storageLocked,
        onSelected: (tier) => setState(() => _tier = tier),
      ),
      const SizedBox(height: 8),
      PlayText(
        _timed
            ? copy.dualTier(_tier.rounds, _tier.windowMs / 1000)
            : copy.dualUntimedTier(_tier.rounds),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(copy.dualTimed),
        subtitle: Text(_timed ? copy.dualTimingHelp : copy.dualUntimedHelp),
        value: _timed,
        onChanged: storageLocked
            ? null
            : (value) => setState(() => _timed = value),
      ),
    ],
  );

  Widget _active(AppLocalizations copy) {
    final run = _run!;
    final grade = _grade;
    final rounds = run.tier.rounds;
    final round = _practice ? 1 : run.answered + (grade == null ? 1 : 0);
    final right = grade == null ? null : grade.spatial && grade.number;
    final brief = PlayAsk.tight(context);
    final ask = PlayAsk(
      _practice
          ? copy.dualPractice
          : run.timed
          ? copy.dualTimingHelp
          : copy.dualUntimedHelp,
      brief: brief,
    );
    final review = PlayAsk(copy.dualReview, brief: brief);
    return PlayFrame(
      round: (run.seed, _practice, round),
      hud: PlayHud(
        onPause: storageLocked ? null : _pause,
        progress: _practice ? 0 : run.answered / rounds,
        figure: _practice ? copy.practice : '$round/$rounds',
        figureLabel: _practice ? null : copy.roundLabel(round, rounds),
      ),
      ask: grade == null ? ask : review,
      asks: [ask, review],
      minBoard: DualPanels.least(context),
      board: DualPanels(
        trial: _trial!,
        visible: _visible,
        review: grade,
        onAnswer: _answer,
      ),
      verdict: right,
      said: right == null
          ? null
          : saidVerdict(
              context,
              right,
              DualPanels.answers(copy, _trial!.cue).join('. '),
            ),
      marks: _practice ? const [] : run.marks,
      total: _practice ? 0 : rounds,
      hold: 1100,
      next: PlayNext(
        label: _practice
            ? copy.practiceDone
            : run.complete
            ? copy.viewResults
            : copy.next,
        auto: !_practice,
        go: storageLocked ? null : _advance,
      ),
      notice: _notice(),
    );
  }

  Widget _result(AppLocalizations copy) {
    final run = _run!;
    return PlayResult(
      title: copy.summary,
      onBack: () => Navigator.maybePop(context),
      figure: copy.scoreCount(run.points, 100),
      marks: run.marks,
      total: run.tier.rounds,
      lines: [copy.sessionScore],
      more: [
        const SizedBox(height: 14),
        for (final channel in DualChannel.values)
          if (run.stats(channel) case final stats)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PlayWell(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    spacing: 4,
                    children: [
                      Text(
                        channel == DualChannel.spatial
                            ? copy.dualSpatial
                            : copy.dualNumber,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      PlayText(
                        [
                          copy.dualChannelCorrect(
                            stats.correct,
                            run.tier.rounds,
                          ),
                          if (run.timed) ...[
                            copy.dualMissCount(stats.missed),
                            switch (stats.medianMs) {
                              final ms? => copy.dualMedian(ms),
                              null => copy.dualNoMedian,
                            },
                          ],
                        ].join('\n'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
      buttons: [
        FilledButton(
          onPressed: () => setState(() {
            _seed = (_seed - 1 + 88661) % DualRun.maxSeed + 1;
            _stage = _Stage.setup;
          }),
          child: Text(copy.repeat, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}
