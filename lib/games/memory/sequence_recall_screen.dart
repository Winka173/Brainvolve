import 'dart:async';

import '../../core/design/skill_palette.dart';
import '../framework/board_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/round_review_action.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_storage_notice.dart';
import '../framework/session_storage_state.dart';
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
  final _scroll = ScrollController();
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
    _scroll.dispose();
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
    _top();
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
    _top();
    _continuePlay();
  });

  void _startPractice() {
    setState(() {
      clearStorageNotice();
      _practice = true;
      _run = SequenceRun(const SequenceDeck.practice());
      _stage = _Stage.playing;
    });
    _top();
  }

  void _top() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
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
    _top();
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
    _top();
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(copy.quitTitle),
        content: Text(_practice ? copy.leaveRoundBody : copy.leaveSavedBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(copy.quit),
          ),
          FilledButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, false),
            child: Text(copy.leaveGameStay),
          ),
        ],
      ),
    );
    if (!mounted) return;
    setState(() => _leaving = false);
    if (confirmed == true) {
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
    _top();
  }

  Future<void> _discard(AppLocalizations copy) async {
    final active = _active;
    if (active == null) {
      _setupAgain();
      return;
    }
    final confirm = await showDialog<bool>(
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
    if (confirm != true || !mounted) return;
    await _write(() async {
      await widget.store.discardSequence(active);
      if (!mounted) return;
      _active = null;
      _setupAgain();
    });
  }

  Widget _reviewAction(AppLocalizations copy, bool locked) => RoundReviewAction(
    outcome: _run == null
        ? null
        : _run!.lastCorrect == _run!.sequence.length
        ? RoundOutcome.right
        : RoundOutcome.wrong,
    title: _run == null
        ? null
        : _run!.lastCorrect == _run!.sequence.length
        ? copy.praise1
        : copy.miss1,
    button: FilledButton(
      autofocus: true,
      onPressed: locked
          ? null
          : () {
              if (_practice) {
                _setupAgain();
              } else if (_run!.phase == SequencePhase.complete) {
                setState(() => _stage = _Stage.result);
                _top();
                FeedbackAudio.play(context, FeedbackCue.complete);
              } else {
                _act(SequenceRun.nextRound);
              }
            },
      child: Text(
        _practice
            ? copy.practiceDone
            : _run!.phase == SequencePhase.complete
            ? copy.viewResults
            : copy.sequenceNextRound,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final locked = storageLocked;
    return PopScope<void>(
      canPop: !locked && !_leaving && !_roundInProgress,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave(copy));
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(copy.sequenceTitle),
          actions: [
            if (_stage == _Stage.playing &&
                _run!.phase != SequencePhase.complete)
              IconButton(
                tooltip: copy.pause,
                onPressed: locked ? null : _pause,
                icon: const Icon(Icons.pause_circle_outline),
              ),
          ],
        ),
        bottomNavigationBar:
            _stage == _Stage.playing &&
                (_run?.phase == SequencePhase.review ||
                    _run?.phase == SequencePhase.complete)
            ? _reviewAction(copy, locked)
            : null,
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (storageBusy)
                      ExcludeSemantics(
                        child: const LinearProgressIndicator(minHeight: 2),
                      )
                    else
                      const SizedBox(height: 2),
                    if (saveStatus case final status?)
                      SessionStorageNotice(
                        status: status,
                        reload: _load,
                        retry: retryStoredSession,
                      ),
                    const SizedBox(height: 12),
                    switch (_stage) {
                      _Stage.setup => _setup(copy, locked),
                      _Stage.playing => BoardSkin(
                        feel: true,
                        skill: GameSkillScope.maybeOf(context),
                        child: _board(copy, locked),
                      ),
                      _Stage.paused => _paused(copy, locked),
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

  String _tierLabel(AppLocalizations copy, SequenceTier tier) => switch (tier) {
    SequenceTier.starter => copy.starter,
    SequenceTier.standard => copy.standard,
    SequenceTier.advanced => copy.advanced,
  };

  Widget _heading(String label) => Semantics(
    header: true,
    child: Text(label, style: Theme.of(context).textTheme.headlineSmall),
  );

  Widget _panel(List<Widget> children) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }

  Widget _setup(AppLocalizations copy, bool locked) {
    final previous = _latest;
    final suggested = previous == null || previous.pace != _pace
        ? null
        : _suggestTier(previous);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(copy.sequenceIntro, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        _panel([
          _heading(copy.difficulty),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final tier in SequenceTier.values)
                ChoiceChip(
                  selected: _tier == tier,
                  label: Text(_tierLabel(copy, tier)),
                  onSelected: locked
                      ? null
                      : (_) => setState(() => _tier = tier),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(copy.sequenceTier(_tier.rounds, _tier.alphabet)),
          if (suggested != null && suggested != _tier)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: locked
                    ? null
                    : () => setState(() => _tier = suggested),
                child: Text(
                  copy.sequenceSuggested(_tierLabel(copy, suggested)),
                ),
              ),
            ),
          const SizedBox(height: 18),
          _heading(copy.sequencePace),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final pace in SequencePace.values)
                ChoiceChip(
                  selected: _pace == pace,
                  label: Text(
                    pace == SequencePace.manual
                        ? copy.sequenceManual
                        : copy.sequenceAutomatic,
                  ),
                  onSelected: locked
                      ? null
                      : (_) => setState(() => _pace = pace),
                ),
            ],
          ),
        ]),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: locked ? null : _start,
          child: Text(copy.start),
        ),
        OutlinedButton(
          onPressed: !locked || saveStatus == SessionSaveStatus.unavailable
              ? _startPractice
              : null,
          child: Text(copy.tutorial),
        ),
        if (previous != null)
          TextButton(
            onPressed: locked
                ? null
                : () {
                    setState(() {
                      _run = previous.replay();
                      _stage = _Stage.result;
                    });
                    _top();
                  },
            child: Text(copy.lastResult),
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

  Widget _paused(AppLocalizations copy, bool locked) => _panel([
    _heading(copy.paused),
    const SizedBox(height: 8),
    Text(copy.sequenceRound(_run!.round + 1, _run!.deck.sequences.length)),
    const SizedBox(height: 16),
    FilledButton(onPressed: locked ? null : _resume, child: Text(copy.resume)),
    TextButton(
      onPressed: locked ? null : () => _discard(copy),
      child: Text(_practice ? copy.practiceDone : copy.discardSession),
    ),
  ]);

  Widget _board(AppLocalizations copy, bool locked) {
    final run = _run!;
    return _panel([
      Text(
        _practice
            ? copy.practice
            : copy.sequenceRound(run.round + 1, run.deck.sequences.length),
      ),
      const SizedBox(height: 8),
      if (run.phase == SequencePhase.observe) ..._observe(copy, run, locked),
      if (run.phase == SequencePhase.recall) ..._recall(copy, run, locked),
      if (run.phase == SequencePhase.review ||
          run.phase == SequencePhase.complete)
        ..._review(copy, run),
    ]);
  }

  List<Widget> _observe(AppLocalizations copy, SequenceRun run, bool locked) {
    final manual = _practice || _pace == SequencePace.manual;
    final theme = Theme.of(context);
    return [
      _heading(copy.sequenceObserve),
      const SizedBox(height: 8),
      Text(copy.sequenceCuePosition(run.cueIndex + 1, run.sequence.length)),
      const SizedBox(height: 14),
      Semantics(
        liveRegion: true,
        label: copy.sequenceCue(
          run.currentCue,
          run.cueIndex + 1,
          run.sequence.length,
        ),
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 120),
                layoutBuilder: (current, _) =>
                    current ?? const SizedBox.shrink(),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutBack,
                  ),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: Text(
                  run.currentCue.toString(),
                  key: ValueKey(run.cueIndex),
                  style: theme.textTheme.displayMedium?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w900,
                    shadows: [
                      Shadow(
                        color: theme.colorScheme.primary.withValues(alpha: .5),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      if (manual) ...[
        const SizedBox(height: 16),
        FilledButton(
          autofocus: true,
          onPressed: locked ? null : () => _act(SequenceRun.nextCue),
          child: Text(
            run.cueIndex + 1 == run.sequence.length
                ? copy.sequenceRecall
                : copy.sequenceNextCue,
          ),
        ),
      ],
    ];
  }

  List<Widget> _recall(AppLocalizations copy, SequenceRun run, bool locked) {
    final answer = run.answer;
    final complete = answer.length == run.sequence.length;
    final undo = answer.isNotEmpty && (_active?.allowsUndo ?? true);
    return [
      _heading(copy.sequenceRecall),
      const SizedBox(height: 8),
      Text(copy.sequenceRecallHelp(run.sequence.length)),
      const SizedBox(height: 10),
      Semantics(
        liveRegion: true,
        child: Text(copy.sequenceEntered(answer.length, run.sequence.length)),
      ),
      const SizedBox(height: 8),
      _tokens(
        List.generate(
          run.sequence.length,
          (i) => i < answer.length ? answer[i] : null,
        ),
      ),
      const SizedBox(height: 16),
      CallbackShortcuts(
        bindings: {
          if (!locked && !complete)
            for (var digit = 1; digit <= run.deck.alphabet; digit++) ...{
              SingleActivator(
                LogicalKeyboardKey(LogicalKeyboardKey.digit0.keyId + digit),
              ): () =>
                  _act(digit.toString()),
              SingleActivator(
                LogicalKeyboardKey(LogicalKeyboardKey.numpad0.keyId + digit),
              ): () =>
                  _act(digit.toString()),
            },
        },
        child: Focus(
          autofocus: true,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var digit = 1; digit <= run.deck.alphabet; digit++)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(52, 52),
                  ),
                  onPressed: locked || complete
                      ? null
                      : () => _act(digit.toString()),
                  child: Text(digit.toString()),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: locked || !undo ? null : () => _act(SequenceRun.undo),
        child: Text(copy.sequenceUndo),
      ),
      FilledButton(
        onPressed: locked || !complete ? null : () => _act(SequenceRun.submit),
        child: Text(copy.check),
      ),
    ];
  }

  Widget _tokens(List<int?> values) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (var index = 0; index < values.length; index++)
        Chip(label: Text(values[index]?.toString() ?? '–')),
    ],
  );

  List<Widget> _review(AppLocalizations copy, SequenceRun run) {
    return [
      _heading(copy.review),
      const SizedBox(height: 8),
      Semantics(
        liveRegion: true,
        child: Text(copy.sequenceCorrect(run.lastCorrect, run.sequence.length)),
      ),
      const SizedBox(height: 16),
      Text(copy.addAnswer),
      _tokens(run.answer),
      const SizedBox(height: 8),
      Text(copy.sequenceExpected),
      _tokens(run.sequence),
    ];
  }

  Widget _result(AppLocalizations copy) {
    final run = _run!;
    return _panel([
      _heading(copy.sequenceResult),
      const SizedBox(height: 12),
      Text(
        copy.colorInAppScore(run.points),
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 8),
      Text(copy.sequencePerfect(run.perfectRounds, run.deck.sequences.length)),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: () {
          _seed = _seed % SequenceDeck.maxSeed + 1;
          _setupAgain();
        },
        child: Text(copy.sequenceNew),
      ),
    ]);
  }
}
