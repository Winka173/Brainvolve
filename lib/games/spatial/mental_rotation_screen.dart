import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_storage_state.dart';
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
    final leave = await showDialog<bool>(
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
    if (leave == true) {
      Navigator.pop(context);
    } else if (!wasPaused &&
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
    return PopScope<void>(
      canPop:
          !storageLocked &&
          (!_inProgress ||
              (_session != null &&
                  (_stage == _Stage.paused || _session!.activeMs == null))),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave(copy);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(copy.rotationTitle),
          actions: [
            if (_stage == _Stage.puzzle)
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
              constraints: const BoxConstraints(maxWidth: 648),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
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
                        _Stage.puzzle => _board(copy),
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
        else if (_pendingSelection != null)
          TextButton(
            onPressed: storageBusy ? null : _saveSelection,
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
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(
                child: Icon(Icons.rotate_right_rounded, size: 36),
              ),
              const SizedBox(height: 10),
              Text(
                copy.rotationIntro,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(copy.difficulty, style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final tier in RotationTier.values)
              ChoiceChip(
                label: Text(switch (tier) {
                  RotationTier.starter => copy.starter,
                  RotationTier.standard => copy.standard,
                  RotationTier.advanced => copy.advanced,
                }),
                selected: _tier == tier,
                onSelected: storageLocked
                    ? null
                    : (_) => setState(() => _tier = tier),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(copy.rotationDifficulty(_tier.rounds, _tier.cells)),
        const SizedBox(height: 16),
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

  Widget _board(AppLocalizations copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final grade = _grade;
    final puzzle = grade?.puzzle ?? _run?.puzzle ?? _example;
    final options = puzzle.options;
    final units = [
      puzzle.reference,
      ...options,
    ].map((shape) => math.max(shape.width, shape.height)).reduce(math.max);
    final round = _practice
        ? copy.practice
        : copy.roundLabel(
            _run!.answered + (grade == null ? 1 : 0),
            _tier.rounds,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(round, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        _reference(copy, puzzle, units, grade != null),
        const SizedBox(height: 14),
        if (grade == null)
          Text(copy.rotationChoose, style: theme.textTheme.titleMedium)
        else
          Semantics(
            liveRegion: true,
            child: Text(
              grade.correct
                  ? copy.rotationCorrect
                  : copy.rotationWrong(_letter(puzzle.answerIndex)),
              style: theme.textTheme.titleMedium,
            ),
          ),
        const SizedBox(height: 9),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 500 && options.length == 3
                ? 3
                : MediaQuery.textScalerOf(context).scale(16) > 25 ||
                      constraints.maxWidth < 250
                ? 1
                : 2;
            final width = (constraints.maxWidth - 10 * (columns - 1)) / columns;
            return Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final (index, option) in options.indexed)
                  SizedBox(
                    width: width,
                    child: _option(copy, puzzle, option, index, units, colors),
                  ),
              ],
            );
          },
        ),
        if (grade != null) ...[
          const SizedBox(height: 14),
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
      ],
    );
  }

  Widget _reference(
    AppLocalizations copy,
    RotationPuzzle puzzle,
    int units,
    bool reveal,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final figure = RotationDiagram(
      shape: puzzle.reference,
      units: units,
      color: colors.onSecondaryContainer,
    );
    final turn = puzzle.turns == 3 ? -1 : puzzle.turns;
    final finalShape = puzzle.options[puzzle.answerIndex];
    final heading = reveal
        ? copy.rotationTurned(
            turn.abs() * 90,
            turn < 0 ? copy.rotationCounterclockwise : copy.rotationClockwise,
          )
        : copy.rotationReference;
    final description = describeRotationShape(
      copy,
      reveal ? finalShape : puzzle.reference,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              label: '$heading. $description',
              child: ExcludeSemantics(
                child: Text(
                  heading,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colors.onSecondaryContainer,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 122,
              child: reveal && !MediaQuery.disableAnimationsOf(context)
                  ? TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: turn * math.pi / 2),
                      duration: const Duration(milliseconds: 360),
                      curve: Curves.easeInOutCubic,
                      child: figure,
                      builder: (context, angle, child) =>
                          Transform.rotate(angle: angle, child: child),
                    )
                  : reveal
                  ? RotationDiagram(
                      shape: finalShape,
                      units: units,
                      color: colors.onSecondaryContainer,
                    )
                  : figure,
            ),
          ],
        ),
      ),
    );
  }

  Widget _option(
    AppLocalizations copy,
    RotationPuzzle puzzle,
    RotationShape shape,
    int index,
    int units,
    ColorScheme colors,
  ) {
    final grade = _grade;
    final caption = copy.rotationOption(_letter(index));
    final correct = grade != null && index == puzzle.answerIndex;
    final chosenWrong = grade != null && index == grade.selection && !correct;
    final status = correct
        ? copy.rotationMatch
        : chosenWrong
        ? copy.rotationSelected
        : '';
    final background = correct
        ? colors.primaryContainer
        : chosenWrong
        ? colors.errorContainer
        : colors.surfaceContainerLow;
    final foreground = correct
        ? colors.onPrimaryContainer
        : chosenWrong
        ? colors.onErrorContainer
        : colors.onSurface;
    return OutlinedButton(
      key: ValueKey('rotation-option-$index'),
      onPressed: grade == null && !storageLocked && _pendingSelection == null
          ? () => _choose(index)
          : null,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        backgroundColor: background,
        foregroundColor: foreground,
        disabledBackgroundColor: background,
        disabledForegroundColor: foreground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Semantics(
        label: '$caption. ${describeRotationShape(copy, shape)} $status'.trim(),
        child: ExcludeSemantics(
          child: Column(
            children: [
              RotationDiagram(shape: shape, units: units, color: foreground),
              const SizedBox(height: 4),
              Text(
                status.isEmpty ? caption : '$caption · $status',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _letter(int index) => String.fromCharCode(65 + index);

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
        _restored ? copy.rotationRestored(_run!.answered) : copy.pauseHelp,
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
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(copy.sessionScore, style: theme.textTheme.titleMedium),
              Text(
                copy.scoreCount(run.points, 100),
                style: theme.textTheme.displaySmall?.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
              const SizedBox(height: 6),
              Text(copy.rotationScore(run.correct, _tier.rounds)),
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
