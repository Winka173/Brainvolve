import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_storage_state.dart';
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
  final _scroll = ScrollController();
  final _remaining = ValueNotifier(1.0);
  Timer? _deadline;
  Timer? _meter;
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
  void dispose() {
    _trainingTime.stop();
    _meter?.cancel();
    _deadline?.cancel();
    _lifecycle.dispose();
    _remaining.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _show(_Stage stage) {
    setState(() => _stage = stage);
    if (_scroll.hasClients) _scroll.jumpTo(0);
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
    if (_scroll.hasClients) _scroll.jumpTo(0);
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
    _remaining.value = 1;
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
    _remaining.value = 1;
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
      _meter = Timer.periodic(const Duration(milliseconds: 100), (_) {
        final ratio =
            _clock.elapsed.inMicroseconds / _tier.deadline.inMicroseconds;
        _remaining.value = (1 - ratio).clamp(0, 1);
      });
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
    _meter?.cancel();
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(copy.quitTitle),
        content: Text(copy.quitBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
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
    } else if (!pausedAlready &&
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
            onPressed: () => Navigator.pop(context),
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
    return PopScope<void>(
      canPop:
          !storageBusy &&
          (!_inProgress ||
              (_session != null &&
                  (_stage == _Stage.pause || _session!.activeMs == null))),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave(copy);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(copy.colorTitle),
          actions: [
            if (_stage == _Stage.prompt || _stage == _Stage.example)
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
              constraints: const BoxConstraints(maxWidth: 626),
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (saveStatus case final status?) _notice(copy, status),
                    if (storageBusy && _stage == _Stage.setup)
                      Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: copy.loadingSession,
                        ),
                      )
                    else
                      switch (_stage) {
                        _Stage.setup => _setup(copy),
                        _Stage.example => _board(copy, example: true),
                        _Stage.prompt => _board(copy, example: false),
                        _Stage.pause => _pausePanel(copy),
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
        if (status == SessionSaveStatus.unavailable ||
            status == SessionSaveStatus.changed)
          TextButton(
            onPressed: storageBusy ? null : _loadCheckpoint,
            child: Text(copy.reloadSession),
          )
        else if (_pending != null)
          TextButton(
            onPressed: storageBusy ? null : _saveAnswer,
            child: Text(copy.retrySaveAnswer),
          )
        else if (_stage == _Stage.pause)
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
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ExcludeSemantics(
                  child: Icon(Icons.palette_outlined, size: 31),
                ),
                const SizedBox(height: 12),
                Text(
                  copy.colorIntro,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onSecondaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(copy.difficulty, style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final tier in ColorConflictTier.values)
              ChoiceChip(
                label: Text(switch (tier) {
                  ColorConflictTier.starter => copy.starter,
                  ColorConflictTier.standard => copy.standard,
                  ColorConflictTier.advanced => copy.advanced,
                }),
                selected: _tier == tier,
                onSelected: storageLocked
                    ? null
                    : (_) => setState(() => _tier = tier),
              ),
          ],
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
        const SizedBox(height: 12),
        if (saveStatus == SessionSaveStatus.unavailable)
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
            child: Text(_temporary ? copy.logicTemporary : copy.colorStart),
          ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: storageLocked ? null : _example,
          child: Text(copy.colorExamples),
        ),
        if (_lastResult case final result?)
          TextButton(
            onPressed: storageLocked
                ? null
                : () {
                    _apply(result);
                    _show(_Stage.result);
                  },
            child: Text(copy.lastResult),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          example
              ? copy.colorExampleRound(index + 1, total)
              : copy.colorRound(index + 1, total),
        ),
        const SizedBox(height: 8),
        if (!example && _timed) ...[
          ExcludeSemantics(
            child: ValueListenableBuilder<double>(
              valueListenable: _remaining,
              builder: (context, value, _) =>
                  LinearProgressIndicator(value: feedback == null ? value : 0),
            ),
          ),
          const SizedBox(height: 10),
        ],
        ColorConflictBoard(
          prompt: prompt,
          palette: example
              ? const [ColorInk.red, ColorInk.blue, ColorInk.green]
              : run!.deck.palette,
          shapeCue: _shapeCue,
          onAnswer: feedback == null && !storageLocked && _pending == null
              ? _pick
              : null,
          feedback: feedback,
        ),
        if (feedback != null) ...[
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _next,
            child: Text(
              example
                  ? (index + 1 == total ? copy.done : copy.colorNextExample)
                  : (index + 1 == total
                        ? copy.colorShowResults
                        : copy.colorNext),
            ),
          ),
        ],
      ],
    );
  }

  Widget _pausePanel(AppLocalizations copy) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ExcludeSemantics(
        child: Icon(Icons.pause_circle_outline_rounded, size: 45),
      ),
      const SizedBox(height: 14),
      Text(
        copy.paused,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 8),
      Text(
        _restored ? copy.colorRestored(_run!.answered) : copy.pauseHelp,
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
    final median = run.medianCorrect;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(copy.colorResults, style: theme.textTheme.headlineMedium),
        ),
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  copy.colorInAppScore(run.points),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  copy.colorAccuracy(run.correct, run.deck.prompts.length),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                if (_timed) ...[
                  const SizedBox(height: 10),
                  Text(copy.colorTimeouts(run.timeouts)),
                  Text(
                    median == null
                        ? copy.colorNoTime
                        : copy.colorMedian(median.inMilliseconds),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (_temporary) ...[
          Text(copy.colorResultLocal),
          const SizedBox(height: 16),
        ],
        FilledButton(
          onPressed: storageLocked ? null : () => _start(nextSeed: true),
          child: Text(copy.colorPlayAgain),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: storageLocked
              ? null
              : () {
                  _session = null;
                  _show(_Stage.setup);
                },
          child: Text(copy.colorSetup),
        ),
      ],
    );
  }
}
