import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/game_definition.dart';
import '../framework/play/play.dart';
import '../framework/session_storage_state.dart';
import '../framework/tier_picker.dart';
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
    return PlayStages(
      skill: SkillAxis.speed,
      canPop:
          !storageLocked &&
          (!_inProgress ||
              (_session != null &&
                  (_stage != _Stage.trial || _session!.activeMs == null))),
      onLeave: () => _leave(copy),
      onPause: _inProgress && _stage != _Stage.paused ? _pause : null,
      child: switch (_stage) {
        _Stage.setup => _setup(copy),
        _Stage.paused => PlayPause(
          title: copy.reactionTitle,
          message: _restored
              ? copy.reactionRestored(_run!.answered)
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
          rules: [copy.reactionIntro, if (_keys) copy.reactionControls],
        ),
        _Stage.result => _result(copy),
        _ => _board(copy),
      },
    );
  }

  Widget? _notice(AppLocalizations copy) => playNotice(
    status: saveStatus,
    busy: storageBusy,
    reload: _load,
    retry: _pending != null
        ? _commit
        : _stage == _Stage.paused
        ? retryStoredSession
        : null,
    retryLabel: _pending != null ? copy.retrySaveAnswer : null,
  );

  Widget _setup(AppLocalizations copy) => PlaySetup(
    title: copy.reactionTitle,
    rule: copy.reactionIntro,
    notice: _notice(copy),
    locked: storageLocked,
    temporary: saveStatus == SessionSaveStatus.unavailable || _temporary,
    onStart: () {
      if (saveStatus == SessionSaveStatus.unavailable || _temporary) {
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
        values: ReactionTier.values,
        selected: _tier,
        locked: storageLocked,
        onSelected: (tier) => setState(() => _tier = tier),
      ),
      const SizedBox(height: 8),
      PlayText(copy.reactionTierInfo(_tier.rounds, _tier.windowMs / 1000)),
    ],
  );

  /// Phones and tablets are not told to press Space or Enter.
  static bool get _keys => switch (defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => false,
    _ => true,
  };

  /// The HUD, one large signal and nothing that moves beside it: the shelf
  /// waits until the trial is over.
  Widget _board(AppLocalizations copy) {
    final grade = _stage == _Stage.feedback ? _feedback : null;
    final measured = _stage == _Stage.trial || _stage == _Stage.saving;
    final rounds = _practice ? 1 : _run!.plan.tier.rounds;
    final round = _practice ? 1 : _run!.answered + (grade == null ? 1 : 0);
    final hit = grade?.kind == ReactionOutcome.hit;
    final message = switch (grade?.kind) {
      ReactionOutcome.hit => copy.reactionHit(grade!.elapsed!.inMilliseconds),
      ReactionOutcome.early => copy.reactionEarly,
      ReactionOutcome.missed => copy.reactionMissed,
      null => null,
    };
    final ready = PlayAsk(
      _attempt > 0 ? copy.reactionRestarted : copy.reactionReady,
      note: _keys ? copy.reactionControls : copy.reactionTryAgain,
      line: _practice ? copy.reactionPracticeHelp : null,
    );
    return PlayFrame(
      round: (_seed, _practice, round),
      hud: PlayHud(
        onPause: _pause,
        progress: _practice ? 0 : _run!.answered / rounds,
        figure: _practice ? copy.practice : '$round/$rounds',
        figureLabel: _practice ? null : copy.roundLabel(round, rounds),
      ),
      ask: message == null
          ? ready
          : PlayAsk(message, note: hit ? null : copy.reactionTryAgain),
      asks: [
        ready,
        PlayAsk(copy.reactionMissed, note: copy.reactionTryAgain),
      ],
      minBoard: 220,
      board: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 520),
          child: grade == null
              ? _signal(copy)
              : PlayPiece(
                  key: const ValueKey('graded'),
                  quick: true,
                  settles: true,
                  look: hit ? PieceLook.right : PieceLook.wrong,
                  content: (look, ink) => _SignalFace(
                    icon: switch (grade.kind) {
                      ReactionOutcome.hit => Icons.bolt_rounded,
                      ReactionOutcome.early => Icons.fast_forward_rounded,
                      ReactionOutcome.missed => Icons.timer_off_outlined,
                    },
                    text: hit
                        ? '${grade.elapsed!.inMilliseconds}\u00a0ms'
                        : message!,
                    ink: ink,
                  ),
                ),
        ),
      ),
      verdict: grade == null ? null : hit,
      said: message == null ? null : saidVerdict(context, hit, message),
      marks: _practice ? const [] : _run!.marks,
      total: _practice ? 0 : rounds,
      quiet: measured,
      hold: 1500,
      action: Visibility.maintain(
        visible: _stage == _Stage.ready,
        child: FilledButton(
          onPressed: _stage == _Stage.ready && !storageLocked ? _arm : null,
          child: Text(copy.reactionBegin, textAlign: TextAlign.center),
        ),
      ),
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

  Widget _signal(AppLocalizations copy) {
    final phase = _stage == _Stage.trial ? _trial!.phase : null;
    // While a tap is being saved the signal stays as the player left it.
    final go =
        phase == ReactionPhase.preparingSignal ||
        phase == ReactionPhase.signalVisible ||
        _stage == _Stage.saving &&
            _pending != null &&
            _pending!.result.kind != ReactionOutcome.early;
    final panel = LayoutBuilder(
      builder: (context, box) {
        final tone = PlayTheme.of(context);
        final aspect = box.maxWidth / box.maxHeight;
        return CustomPaint(
          foregroundPainter:
              _focused &&
                  _stage == _Stage.trial &&
                  FocusManager.instance.highlightMode ==
                      FocusHighlightMode.traditional
              ? _FocusLine(tone.focus)
              : null,
          child: go
              ? CuePiece(
                  aspect: aspect,
                  most: double.infinity,
                  face: PlayTone.lit,
                  child: _SignalFace(
                    icon: Icons.play_arrow_rounded,
                    text: copy.reactionGo,
                    ink: PlayTone.onFace,
                  ),
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    CuePiece.empty(aspect: aspect, most: double.infinity),
                    if (_stage == _Stage.trial)
                      _SignalFace(
                        icon: Icons.hourglass_empty_rounded,
                        text: copy.reactionWait,
                        ink: tone.ink,
                      ),
                  ],
                ),
        );
      },
    );
    if (_stage != _Stage.trial) return ExcludeSemantics(child: panel);
    return Focus(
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
        label: go ? copy.reactionGo : copy.reactionWait,
        liveRegion: true,
        onTap: _respond,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            if ((event.buttons & kPrimaryButton) != 0) _respond();
          },
          child: ExcludeSemantics(child: panel),
        ),
      ),
    );
  }

  Widget _result(AppLocalizations copy) {
    final run = _run!;
    final median = run.median;
    return PlayResult(
      title: copy.summary,
      onBack: () => Navigator.maybePop(context),
      figure: copy.scoreCount(run.points, 100),
      marks: run.marks,
      total: run.plan.tier.rounds,
      lines: [
        copy.reactionBreakdown(run.hits, run.early, run.missed),
        median == null
            ? copy.reactionNoTime
            : copy.reactionMedian(median.inMilliseconds),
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

/// A large icon over a few words, on the signal and on its verdict.
class _SignalFace extends StatelessWidget {
  const _SignalFace({
    required this.icon,
    required this.text,
    required this.ink,
  });

  final IconData icon;
  final String text;
  final Color ink;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: box.maxHeight * .34, color: ink),
        SizedBox(
          height: box.maxHeight * .3,
          child: PieceText(text, color: ink, size: 40),
        ),
      ],
    ),
  );
}

class _FocusLine extends CustomPainter {
  const _FocusLine(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    RRect.fromRectAndRadius(
      (Offset.zero & size).inflate(4),
      const Radius.circular(34),
    ),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3,
  );

  @override
  bool shouldRepaint(_FocusLine old) => old.color != color;
}
