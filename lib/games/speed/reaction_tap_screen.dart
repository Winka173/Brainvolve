import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_storage_state.dart';
import 'reaction_tap_rules.dart';
import 'reaction_tap_session.dart';

enum _Stage { setup, ready, trial, saving, feedback, paused, result }

class ReactionTapScreen extends StatefulWidget {
  const ReactionTapScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.now,
  });

  final int initialSeed;
  final ReactionSessionStore store;
  final Duration Function()? now;

  @override
  State<ReactionTapScreen> createState() => _ReactionTapScreenState();
}

class _ReactionTapScreenState
    extends SessionStorageState<ReactionTapScreen, ReactionSessionConflict> {
  late int _seed = widget.initialSeed;
  late final Duration Function() _now;
  late final _trainingTime = ActiveTrainingClock(
    elapsedMilliseconds: () => _now().inMilliseconds,
  );
  late final AppLifecycleListener _lifecycle;
  final _targetFocus = FocusNode();
  _Stage _stage = _Stage.setup;
  _Stage _pausedFrom = _Stage.ready;
  ReactionTier _tier = ReactionTier.starter;
  ReactionRun? _run;
  ReactionTrial? _trial;
  ReactionResult? _feedback;
  Timer? _timer;
  int _attempt = 0;
  bool _practice = false;
  bool _focused = false;
  bool _confirming = false;
  bool _temporary = false;
  bool _restored = false;
  ReactionSession? _session;
  ReactionSession? _lastResult;
  ({ReactionResult result, int? activeMs})? _pending;

  bool get _inProgress => _stage != _Stage.setup && _stage != _Stage.result;

  @override
  void initState() {
    super.initState();
    final stopwatch = Stopwatch()..start();
    _now = widget.now ?? () => stopwatch.elapsed;
    _lifecycle = AppLifecycleListener(onInactive: _pause, onHide: _pause);
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _trainingTime.stop();
    _targetFocus.dispose();
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() => storeSession(() async {
    _trainingTime.restore(null);
    final active = await widget.store.activeReaction();
    final latest = await widget.store.latestReactionResult();
    if (!mounted) return;
    setState(() {
      _session = null;
      _lastResult = latest;
      _temporary = false;
      _pending = null;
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
    _pending = null;
    _stage = _Stage.setup;
  }

  void _apply(ReactionSession session) {
    _session = session;
    _trainingTime.restore(session.activeMs);
    _seed = session.seed;
    _tier = session.tier;
    _run = session.replay();
    _practice = false;
    if (session.completedMs != null) _lastResult = session;
  }

  void _restore(ReactionSession session) {
    _apply(session);
    _attempt = 1 + Random().nextInt(1000);
    _restored = true;
    _pausedFrom = _Stage.ready;
    _stage = _Stage.paused;
  }

  Future<void> _start({bool practice = false, bool freshSeed = false}) async {
    final seed = freshSeed
        ? (_seed - 1 + 104729) % ReactionPlan.maxSeed + 1
        : _seed;
    if (practice || _temporary) {
      _trainingTime.restore(null);
      setState(() {
        _session = null;
        _seed = seed;
        _practice = practice;
        _run = practice
            ? null
            : ReactionRun(ReactionPlan(seed: seed, tier: _tier));
        _attempt = 0;
        _restored = false;
        _stage = _Stage.ready;
      });
      return;
    }
    await storeSession(() async {
      final session = await widget.store.startReaction(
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
          _attempt = 0;
          _restored = false;
          _stage = _Stage.ready;
        }
      });
    });
  }

  void _arm() {
    if (_stage != _Stage.ready) return;
    FeedbackAudio.silenceEnabledGame(context);
    final plan =
        _run?.plan ?? ReactionPlan(seed: _seed, tier: ReactionTier.starter);
    final trial = ReactionTrial(
      wait: plan.delay(_run?.answered ?? 0, attempt: _attempt),
      window: _practice ? null : plan.tier.window,
      now: _now,
    );
    setState(() {
      _trial = trial;
      _stage = _Stage.trial;
      _trainingTime.start();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && identical(_trial, trial) && _stage == _Stage.trial) {
        _targetFocus.requestFocus();
      }
    });
    _scheduleSignal(trial);
  }

  void _scheduleSignal(ReactionTrial trial) {
    _timer = Timer(trial.waitRemaining, () {
      if (!mounted || !identical(_trial, trial) || _stage != _Stage.trial) {
        return;
      }
      if (!trial.prepareSignal()) {
        _scheduleSignal(trial);
        return;
      }
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            _stage != _Stage.trial ||
            !identical(_trial, trial) ||
            !trial.presentSignal()) {
          return;
        }
        _scheduleExpiry(trial);
      });
    });
  }

  void _scheduleExpiry(ReactionTrial trial) {
    final remaining = trial.responseRemaining;
    if (remaining == null) return;
    _timer = Timer(remaining, () {
      if (!mounted || !identical(_trial, trial) || _stage != _Stage.trial) {
        return;
      }
      final result = trial.expire();
      if (result == null) {
        _scheduleExpiry(trial);
      } else {
        _finish(result);
      }
    });
  }

  void _respond() {
    if (_stage != _Stage.trial) return;
    final result = _trial?.press();
    if (result != null) _finish(result);
  }

  void _finish(ReactionResult result) {
    _timer?.cancel();
    final activeMs = _trainingTime.stop();
    if (_session != null) {
      _pending = (result: result, activeMs: activeMs);
      setState(() => _stage = _Stage.saving);
      _commit();
      return;
    }
    _showFeedback(result);
  }

  Future<void> _commit() => storeSession(() async {
    final pending = _pending!;
    final saved = await widget.store.saveReaction(
      _session!,
      pending.result,
      activeMs: pending.activeMs,
    );
    if (!mounted) return;
    _session = saved;
    _pending = null;
    if (saved.completedMs != null) _lastResult = saved;
    _showFeedback(pending.result);
  });

  void _showFeedback(ReactionResult result) {
    _run?.record(result);
    setState(() {
      _feedback = result;
      if (_stage == _Stage.paused) {
        _pausedFrom = _Stage.feedback;
      } else {
        _stage = _Stage.feedback;
      }
    });
    if (_stage == _Stage.feedback) {
      FeedbackAudio.outcome(
        context,
        correct: result.kind == ReactionOutcome.hit,
      );
    }
  }

  void _next() {
    if (_stage != _Stage.feedback) return;
    setState(() {
      _attempt = 0;
      _stage = _practice
          ? _Stage.setup
          : _run!.complete
          ? _Stage.result
          : _Stage.ready;
    });
    if (_stage == _Stage.result) {
      FeedbackAudio.play(context, FeedbackCue.complete);
    }
  }

  Future<void> _pause() async {
    if (_stage != _Stage.trial &&
        _stage != _Stage.saving &&
        _stage != _Stage.ready &&
        _stage != _Stage.feedback) {
      return;
    }
    _timer?.cancel();
    final activeMs = _trainingTime.stop();
    if (_stage == _Stage.trial) {
      _trial?.interrupt();
      _attempt++;
      _pausedFrom = _Stage.ready;
    } else {
      _pausedFrom = _stage;
    }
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
      final saved = await widget.store.saveReactionActiveTime(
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
      _stage = _pausedFrom;
      _restored = false;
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(copy.quitTitle),
        content: Text(copy.quitBody),
        actions: [
          TextButton(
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
    if (confirmed == true) {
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
      await widget.store.discardReaction(session);
      if (!mounted) return;
      setState(() {
        _session = null;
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
                  (_stage != _Stage.trial || _session!.activeMs == null))),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(copy);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(copy.reactionTitle),
          actions: [
            if (_inProgress && _stage != _Stage.paused)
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
              constraints: const BoxConstraints(maxWidth: 552),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (saveStatus case final status?) _notice(copy, status),
                    if (storageBusy &&
                        (_stage == _Stage.setup || _stage == _Stage.saving))
                      Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: _stage == _Stage.saving
                              ? copy.savingSession
                              : copy.loadingSession,
                        ),
                      )
                    else
                      switch (_stage) {
                        _Stage.setup => _setup(copy),
                        _Stage.ready => _ready(copy),
                        _Stage.trial => _target(copy),
                        _Stage.saving => const SizedBox.shrink(),
                        _Stage.feedback => _response(copy),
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

  Widget _notice(AppLocalizations copy, SessionSaveStatus status) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(switch (status) {
            SessionSaveStatus.unavailable => copy.storageUnavailable,
            SessionSaveStatus.failed => copy.storageWriteFailed,
            SessionSaveStatus.changed => copy.storageChanged,
          }),
        ),
        if (status != SessionSaveStatus.failed)
          TextButton(
            onPressed: storageBusy ? null : _load,
            child: Text(copy.reloadSession),
          )
        else if (_pending != null)
          TextButton(
            onPressed: storageBusy ? null : _commit,
            child: Text(copy.retrySaveAnswer),
          )
        else if (_stage == _Stage.paused)
          TextButton(
            onPressed: storageBusy ? null : retryStoredSession,
            child: Text(copy.retrySavingProgress),
          ),
      ],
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
            borderRadius: BorderRadius.circular(23),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(
                child: Icon(Icons.bolt_outlined, size: 38),
              ),
              const SizedBox(height: 8),
              Text(
                copy.reactionIntro,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onTertiaryContainer,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(copy.difficulty, style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final tier in ReactionTier.values)
              ChoiceChip(
                label: Text(switch (tier) {
                  ReactionTier.starter => copy.starter,
                  ReactionTier.standard => copy.standard,
                  ReactionTier.advanced => copy.advanced,
                }),
                selected: tier == _tier,
                onSelected: storageLocked
                    ? null
                    : (_) => setState(() => _tier = tier),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(copy.reactionTierInfo(_tier.rounds, _tier.windowMs / 1000)),
        const SizedBox(height: 12),
        if (saveStatus == SessionSaveStatus.unavailable || _temporary)
          FilledButton(
            onPressed: storageLocked
                ? null
                : () {
                    _temporary = true;
                    clearStorageNotice();
                    _start();
                  },
            child: Text(copy.logicTemporary),
          )
        else
          FilledButton(
            onPressed: storageLocked ? null : _start,
            child: Text(copy.start),
          ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: storageLocked ? null : () => _start(practice: true),
          child: Text(copy.tutorial),
        ),
        if (_lastResult case final result?)
          TextButton(
            onPressed: storageLocked
                ? null
                : () => setState(() {
                    _apply(result);
                    _stage = _Stage.result;
                  }),
            child: Text(copy.lastResult),
          ),
      ],
    );
  }

  String _roundLabel(AppLocalizations copy, {bool graded = false}) => _practice
      ? copy.practice
      : copy.roundLabel(_run!.answered + (graded ? 0 : 1), _tier.rounds);

  Widget _ready(AppLocalizations copy) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(_roundLabel(copy), style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 12),
      Text(
        _attempt > 0 ? copy.reactionRestarted : copy.reactionReady,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 8),
      Text(copy.reactionControls),
      if (_practice) ...[
        const SizedBox(height: 6),
        Text(copy.reactionPracticeHelp),
      ],
      const SizedBox(height: 16),
      FilledButton(
        onPressed: storageLocked ? null : _arm,
        child: Text(copy.reactionBegin),
      ),
    ],
  );

  Widget _target(AppLocalizations copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final phase = _trial!.phase;
    final go =
        phase == ReactionPhase.preparingSignal ||
        phase == ReactionPhase.signalVisible;
    final title = go ? copy.reactionGo : copy.reactionWait;
    final foreground = go ? colors.onPrimary : colors.onSecondaryContainer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_roundLabel(copy), style: theme.textTheme.labelLarge),
        const SizedBox(height: 9),
        Focus(
          focusNode: _targetFocus,
          onFocusChange: (focused) {
            if (mounted && _stage == _Stage.trial) {
              setState(() => _focused = focused);
            }
          },
          onKeyEvent: (_, event) {
            if (event.logicalKey != LogicalKeyboardKey.space &&
                event.logicalKey != LogicalKeyboardKey.enter) {
              return KeyEventResult.ignored;
            }
            if (event is KeyDownEvent) _respond();
            return KeyEventResult.handled;
          },
          child: Semantics(
            button: true,
            label: title,
            liveRegion: true,
            onTap: _respond,
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (event) {
                if ((event.buttons & kPrimaryButton) != 0) _respond();
              },
              child: ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 240),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: go ? colors.primary : colors.secondaryContainer,
                    border: Border.all(
                      color: _focused
                          ? colors.onSurface
                          : colors.outlineVariant,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        go
                            ? Icons.play_arrow_rounded
                            : Icons.hourglass_empty_rounded,
                        size: 58,
                        color: foreground,
                      ),
                      const SizedBox(height: 9),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: foreground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _response(AppLocalizations copy) {
    final theme = Theme.of(context);
    final grade = _feedback!;
    final message = switch (grade.kind) {
      ReactionOutcome.hit => copy.reactionHit(grade.elapsed!.inMilliseconds),
      ReactionOutcome.early => copy.reactionEarly,
      ReactionOutcome.missed => copy.reactionMissed,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _roundLabel(copy, graded: true),
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: Text(message, style: theme.textTheme.headlineMedium),
        ),
        if (grade.kind != ReactionOutcome.hit) ...[
          const SizedBox(height: 8),
          Text(copy.reactionTryAgain),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _next,
          child: Text(
            _practice
                ? copy.practiceDone
                : _run!.complete
                ? copy.viewResults
                : copy.next,
          ),
        ),
      ],
    );
  }

  Widget _paused(AppLocalizations copy) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ExcludeSemantics(
        child: Icon(Icons.pause_circle_outline_rounded, size: 46),
      ),
      const SizedBox(height: 12),
      Text(
        copy.paused,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 8),
      Text(
        _restored ? copy.reactionRestored(_run!.answered) : copy.pauseHelp,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: storageLocked ? null : _resume,
        child: Text(copy.resume),
      ),
      if (_session != null && _session!.completedMs == null)
        TextButton(
          onPressed: storageLocked ? null : () => _discard(copy),
          child: Text(copy.discardSession),
        ),
    ],
  );

  Widget _result(AppLocalizations copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final run = _run!;
    final median = run.median;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(copy.summary, style: theme.textTheme.headlineMedium),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.tertiaryContainer,
            borderRadius: BorderRadius.circular(23),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(copy.sessionScore, style: theme.textTheme.titleMedium),
              Text(
                copy.scoreCount(run.points, 100),
                style: theme.textTheme.displaySmall?.copyWith(
                  color: colors.onTertiaryContainer,
                ),
              ),
              const SizedBox(height: 7),
              Text(copy.reactionBreakdown(run.hits, run.early, run.missed)),
              Text(
                median == null
                    ? copy.reactionNoTime
                    : copy.reactionMedian(median.inMilliseconds),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_temporary) ...[
          Text(copy.sessionOnlyResult),
          const SizedBox(height: 14),
        ],
        FilledButton(
          onPressed: storageLocked ? null : () => _start(freshSeed: true),
          child: Text(copy.playAnotherSession),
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
