import 'dart:async';
import '../../core/design/skill_palette.dart';
import '../framework/board_kit.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/round_review_action.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_pause_panel.dart';
import '../framework/session_storage_notice.dart';
import '../framework/session_storage_state.dart';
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
  final _scroll = ScrollController();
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
  void dispose() {
    _timer?.cancel();
    _trainingTime.stop();
    _lifecycle.dispose();
    _scroll.dispose();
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

  void _top() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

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
    _top();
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
    _top();
  }

  Future<void> _discard(AppLocalizations copy) async {
    final session = _session;
    if (session == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(copy.discardTitle),
        content: Text(copy.quitBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(copy.discardSession),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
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

  Widget _reviewAction(AppLocalizations copy) => RoundReviewAction(
    outcome: switch (_grade) {
      final g? =>
        g.spatial && g.number ? RoundOutcome.right : RoundOutcome.wrong,
      null => null,
    },
    title: switch (_grade) {
      final g? => g.spatial && g.number ? copy.praise1 : copy.miss1,
      null => null,
    },
    button: FilledButton(
      // Enter or Space carries on from the feedback sheet.
      autofocus: true,
      onPressed: _advance,
      child: Text(
        _practice
            ? copy.practiceDone
            : _run!.complete
            ? copy.viewResults
            : copy.next,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return PopScope<void>(
      canPop:
          !storageLocked &&
          (_stage != _Stage.active || _session?.activeMs == null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(copy.dualTitle),
          actions: [
            if (_stage == _Stage.active)
              IconButton(
                icon: const Icon(Icons.pause_circle_outline),
                tooltip: copy.pause,
                onPressed: storageLocked ? null : _pause,
              ),
          ],
        ),
        bottomNavigationBar: _stage == _Stage.active && _grade != null
            ? _reviewAction(copy)
            : null,
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 866),
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 15, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (storageBusy)
                      LinearProgressIndicator(
                        semanticsLabel: copy.loadingSession,
                      ),
                    if (saveStatus case final status?)
                      SessionStorageNotice(
                        status: status,
                        reload: _load,
                        retry: retryStoredSession,
                      ),
                    switch (_stage) {
                      _Stage.setup => _setup(copy),
                      _Stage.active => BoardSkin(
                        feel: true,
                        skill: GameSkillScope.maybeOf(context),
                        child: _active(copy),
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

  Widget _heading(String text) => Semantics(
    header: true,
    child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
  );

  Widget _center(Widget child) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 510),
      child: child,
    ),
  );

  Widget _setup(AppLocalizations copy) => _center(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(copy.dualIntro, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 15),
        Text(copy.dualSpatialHelp),
        const SizedBox(height: 7),
        Text(copy.dualNumberHelp),
        const SizedBox(height: 23),
        _heading(copy.difficulty),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tier in DualTier.values)
              ChoiceChip(
                selected: tier == _tier,
                label: Text(switch (tier) {
                  DualTier.starter => copy.starter,
                  DualTier.standard => copy.standard,
                  DualTier.advanced => copy.advanced,
                }),
                onSelected: storageLocked
                    ? null
                    : (_) => setState(() => _tier = tier),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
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
        const SizedBox(height: 18),
        FilledButton(
          onPressed: storageLocked ? null : _start,
          child: Text(copy.dualStart),
        ),
        OutlinedButton(
          onPressed: storageLocked ? null : _startPractice,
          child: Text(copy.practice),
        ),
        if (_latest != null)
          TextButton(
            onPressed: storageLocked
                ? null
                : () => setState(() {
                    _run = _latest!.replay();
                    _stage = _Stage.result;
                  }),
            child: Text(copy.lastResult),
          ),
      ],
    ),
  );

  Widget _active(AppLocalizations copy) {
    final run = _run!;
    final grade = _grade;
    final round = _practice ? 1 : run.answered + (grade == null ? 1 : 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _practice
              ? copy.practiceNote
              : copy.roundLabel(round, run.tier.rounds),
        ),
        const SizedBox(height: 5),
        if (grade != null) _heading(copy.dualReview),
        const SizedBox(height: 6),
        Text(
          _practice
              ? copy.dualPractice
              : run.timed
              ? copy.dualTimingHelp
              : copy.dualUntimedHelp,
        ),
        const SizedBox(height: 15),
        DualPanels(
          trial: _trial!,
          visible: _visible,
          review: grade,
          onAnswer: _answer,
        ),
      ],
    );
  }

  Widget _paused(AppLocalizations copy) => _center(
    SessionPausePanel(
      message: _restored ? copy.dualRestored(_run!.answered) : copy.pauseHelp,
      locked: storageLocked,
      onResume: _resume,
      onDiscard: _session != null ? () => _discard(copy) : null,
    ),
  );

  Widget _result(AppLocalizations copy) {
    final run = _run!;
    final theme = Theme.of(context);
    return _center(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heading(copy.summary),
          const SizedBox(height: 12),
          Text(copy.sessionScore),
          Text(
            copy.scoreCount(run.points, 100),
            style: theme.textTheme.displaySmall,
          ),
          const SizedBox(height: 14),
          for (final channel in DualChannel.values)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      channel == DualChannel.spatial
                          ? copy.dualSpatial
                          : copy.dualNumber,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      copy.dualChannelCorrect(
                        run.stats(channel).correct,
                        run.tier.rounds,
                      ),
                    ),
                    if (run.timed) ...[
                      Text(copy.dualMissCount(run.stats(channel).missed)),
                      Text(switch (run.stats(channel).medianMs) {
                        final ms? => copy.dualMedian(ms),
                        null => copy.dualNoMedian,
                      }),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => setState(() {
              _seed = (_seed - 1 + 88661) % DualRun.maxSeed + 1;
              _stage = _Stage.setup;
            }),
            child: Text(copy.repeat),
          ),
        ],
      ),
    );
  }
}
