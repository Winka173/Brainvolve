import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_storage_notice.dart';
import '../framework/session_storage_state.dart';
import 'number_sequence_rules.dart';
import 'number_sequence_session.dart';

enum _SequenceStage { setup, puzzle, paused, result }

class NumberSequenceScreen extends StatefulWidget {
  const NumberSequenceScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NumberSequenceStore store;

  @override
  State<NumberSequenceScreen> createState() => _NumberSequenceScreenState();
}

class _NumberSequenceScreenState
    extends SessionStorageState<NumberSequenceScreen, NumberSequenceConflict> {
  final _clock = ActiveTrainingClock();
  final _scroll = ScrollController();
  late final AppLifecycleListener _lifecycle;
  late int _seed = widget.initialSeed;
  var _stage = _SequenceStage.setup;
  var _tier = NumberSequenceTier.starter;
  bool _practice = false;
  NumberSequenceRun? _run;
  NumberSequenceSession? _active;
  NumberSequenceSession? _latest;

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
    _clock.stop();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _write(Future<void> Function() action, {bool opening = false}) =>
      storeSession(action, opening: opening, retainForRetry: true);

  Future<void> _load() => _write(() async {
    final current = await widget.store.activeNumberSequence();
    final latest = await widget.store.latestNumberSequence();
    if (!mounted) return;
    setState(() {
      _active = current;
      _latest = latest;
      _run = current?.replay();
      _practice = false;
      _clock.restore(current?.activeMs);
      _stage = current == null ? _SequenceStage.setup : _SequenceStage.paused;
      if (current != null) {
        _seed = current.seed;
        _tier = current.tier;
      }
    });
    _top();
  }, opening: true);

  Future<void> _start() => _write(() async {
    final session = await widget.store.startNumberSequence(
      seed: _seed,
      tier: _tier,
    );
    if (!mounted) return;
    setState(() {
      _active = session;
      _run = session.replay();
      final fresh =
          session.revision == 0 &&
          session.tier == _tier &&
          session.seed == _seed;
      _seed = session.seed;
      _tier = session.tier;
      _clock.restore(session.activeMs);
      _stage = fresh && _foreground
          ? _SequenceStage.puzzle
          : _SequenceStage.paused;
    });
    _top();
    _startClock();
  });

  void _startPractice() {
    setState(() {
      clearStorageNotice();
      _practice = true;
      _run = NumberSequenceRun(const NumberSequenceDeck.practice());
      _stage = _SequenceStage.puzzle;
    });
    _top();
  }

  void _top() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _startClock() {
    if (_foreground && _stage == _SequenceStage.puzzle && !_run!.reviewing) {
      _clock.start();
    }
  }

  void _act(String action) {
    if (_stage != _SequenceStage.puzzle || storageLocked) return;
    final advancing = action == NumberSequenceRun.advanceAction;
    if (advancing ? !_run!.reviewing || _run!.complete : _run!.reviewing) {
      return;
    }
    if (_practice) {
      setState(() => _run!.apply(action));
      _feedback();
      return;
    }
    final previous = _active!;
    final elapsed = _clock.stop()!;
    _write(() async {
      final saved = await widget.store.saveNumberSequence(
        previous,
        action,
        activeMs: elapsed,
      );
      if (!mounted) return;
      setState(() {
        _run = saved.replay();
        if (saved.completedMs != null) {
          _active = null;
          _latest = saved;
          _stage = _SequenceStage.puzzle;
        } else {
          _active = saved;
        }
      });
      if (advancing) {
        _top();
        _startClock();
      } else {
        _feedback();
      }
    });
  }

  void _feedback() {
    if (_foreground && _stage == _SequenceStage.puzzle) {
      FeedbackAudio.outcome(context, correct: _run!.correct);
    }
  }

  Future<void> _pause() async {
    if (_stage != _SequenceStage.puzzle || _run!.complete) return;
    final elapsed = _clock.stop();
    setState(() => _stage = _SequenceStage.paused);
    _top();
    final active = _active;
    if (active == null ||
        elapsed == null ||
        elapsed == active.activeMs ||
        storageLocked) {
      return;
    }
    await _write(() async {
      final saved = await widget.store.saveNumberSequenceTime(active, elapsed);
      if (mounted) _active = saved;
    });
  }

  void _resume() {
    if (!_foreground) return;
    setState(() => _stage = _SequenceStage.puzzle);
    _top();
    _startClock();
  }

  Future<void> _leave() async {
    if (_stage != _SequenceStage.puzzle || storageLocked) return;
    await _pause();
    if (mounted && saveStatus == null) Navigator.pop(context);
  }

  void _setup() {
    setState(() {
      _stage = _SequenceStage.setup;
      _run = null;
      _practice = false;
      _clock.restore(null);
    });
    _top();
  }

  Future<void> _discard(AppLocalizations copy) async {
    if (_practice) {
      _setup();
      return;
    }
    final active = _active!;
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
    if (confirmed != true || !mounted) return;
    await _write(() async {
      await widget.store.discardNumberSequence(active);
      if (!mounted) return;
      _active = null;
      _setup();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final locked = storageLocked;
    return PopScope<void>(
      canPop: !locked && (_stage != _SequenceStage.puzzle || _active == null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(copy.numberSequenceTitle),
          actions: [
            if (_stage == _SequenceStage.puzzle && !_run!.complete)
              IconButton(
                tooltip: copy.pause,
                onPressed: locked ? null : _pause,
                icon: const Icon(Icons.pause_circle_outline),
              ),
          ],
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (storageBusy)
                      const ExcludeSemantics(
                        child: LinearProgressIndicator(minHeight: 2),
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
                    ...switch (_stage) {
                      _SequenceStage.setup => _options(copy, locked),
                      _SequenceStage.puzzle => _puzzle(copy, locked),
                      _SequenceStage.paused => _paused(copy, locked),
                      _SequenceStage.result => _results(copy),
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

  Widget _heading(String label) => Semantics(
    header: true,
    child: Text(label, style: Theme.of(context).textTheme.headlineSmall),
  );

  String _tierLabel(AppLocalizations copy, NumberSequenceTier tier) =>
      switch (tier) {
        NumberSequenceTier.starter => copy.starter,
        NumberSequenceTier.standard => copy.standard,
        NumberSequenceTier.advanced => copy.advanced,
      };

  List<Widget> _options(AppLocalizations copy, bool locked) => [
    Text(
      copy.numberSequenceIntro,
      style: Theme.of(context).textTheme.titleLarge,
    ),
    const SizedBox(height: 20),
    _heading(copy.difficulty),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      children: [
        for (final tier in NumberSequenceTier.values)
          ChoiceChip(
            selected: _tier == tier,
            label: Text(_tierLabel(copy, tier)),
            onSelected: locked ? null : (_) => setState(() => _tier = tier),
          ),
      ],
    ),
    const SizedBox(height: 12),
    Text(copy.numberSequenceScope(_tier.rounds, _tier.rules.length)),
    const SizedBox(height: 16),
    FilledButton(onPressed: locked ? null : _start, child: Text(copy.start)),
    const SizedBox(height: 8),
    OutlinedButton(
      onPressed: !locked || saveStatus == SessionSaveStatus.unavailable
          ? _startPractice
          : null,
      child: Text(copy.tutorial),
    ),
    if (_latest != null)
      TextButton(
        onPressed: locked
            ? null
            : () {
                setState(() {
                  _run = _latest!.replay();
                  _stage = _SequenceStage.result;
                });
                _top();
              },
        child: Text(copy.lastResult),
      ),
  ];

  List<Widget> _paused(AppLocalizations copy, bool locked) => [
    _heading(copy.paused),
    const SizedBox(height: 8),
    Text(copy.sequenceRound(_run!.round + 1, _run!.deck.puzzles.length)),
    const SizedBox(height: 16),
    FilledButton(onPressed: locked ? null : _resume, child: Text(copy.resume)),
    TextButton(
      onPressed: locked ? null : () => _discard(copy),
      child: Text(_practice ? copy.practiceDone : copy.discardSession),
    ),
  ];

  List<Widget> _puzzle(AppLocalizations copy, bool locked) {
    final run = _run!;
    final puzzle = run.puzzle;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return [
      Text(
        _practice
            ? copy.practice
            : copy.sequenceRound(run.round + 1, run.deck.puzzles.length),
      ),
      const SizedBox(height: 8),
      _heading(copy.numberSequencePrompt),
      const SizedBox(height: 8),
      Text(copy.numberSequenceRule(puzzle.rule.name)),
      const SizedBox(height: 16),
      Semantics(
        label: copy.numberSequenceShown(puzzle.terms.join(', ')),
        excludeSemantics: true,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final term in [
              ...puzzle.terms.map((value) => value.toString()),
              '?',
            ])
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Text(
                    term,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (index, value) in puzzle.choices.indexed)
            FilledButton.tonal(
              style: FilledButton.styleFrom(minimumSize: const Size(76, 52)),
              onPressed: locked || run.reviewing
                  ? null
                  : () => _act(index.toString()),
              child: Text(value.toString()),
            ),
        ],
      ),
      if (run.reviewing) ...[
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Text(
            run.correct
                ? copy.numberSequenceRight(puzzle.answer)
                : copy.numberSequenceFeedback(
                    puzzle.choices[run.selected!],
                    puzzle.answer,
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Text(copy.numberSequenceExplanation(_calculation(puzzle))),
        const SizedBox(height: 16),
        FilledButton(
          autofocus: true,
          onPressed: locked
              ? null
              : () {
                  if (_practice) {
                    _setup();
                  } else if (run.complete) {
                    setState(() => _stage = _SequenceStage.result);
                    _top();
                    FeedbackAudio.play(context, FeedbackCue.complete);
                  } else {
                    _act(NumberSequenceRun.advanceAction);
                  }
                },
          child: Text(
            _practice
                ? copy.practiceDone
                : run.complete
                ? copy.viewResults
                : copy.sequenceNextRound,
          ),
        ),
      ],
    ];
  }

  String _calculation(NumberPuzzle puzzle) => [
    puzzle.base.toString(),
    if (puzzle.multiplier != 1) '× ${puzzle.multiplier}',
    if (puzzle.adjustment > 0) '+ ${puzzle.adjustment}',
    if (puzzle.adjustment < 0) '− ${puzzle.adjustment.abs()}',
    '= ${puzzle.answer}',
  ].join(' ');

  List<Widget> _results(AppLocalizations copy) {
    final run = _run!;
    return [
      _heading(copy.numberSequenceResult),
      const SizedBox(height: 12),
      Text(
        copy.colorInAppScore(run.points),
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      Text(
        copy.numberSequenceCorrect(run.totalCorrect, run.deck.puzzles.length),
      ),
      const SizedBox(height: 18),
      FilledButton(
        onPressed: () {
          _seed = _seed % NumberSequenceDeck.maxSeed + 1;
          _setup();
        },
        child: Text(copy.sequenceNew),
      ),
    ];
  }
}
