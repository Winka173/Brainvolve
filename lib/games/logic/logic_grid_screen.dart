import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_storage_state.dart';
import 'logic_grid_rules.dart';
import 'logic_session.dart';

class LogicGridScreen extends StatefulWidget {
  const LogicGridScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.elapsedMilliseconds,
  });

  final int initialSeed;
  final LogicSessionStore store;
  final int Function()? elapsedMilliseconds;

  @override
  State<LogicGridScreen> createState() => _LogicGridScreenState();
}

class _LogicGridScreenState
    extends SessionStorageState<LogicGridScreen, LogicSessionConflict> {
  static const practiceSeed = 71;

  late int _seed = widget.initialSeed;
  late final AppLifecycleListener _lifecycle;
  late final _trainingTime = ActiveTrainingClock(
    elapsedMilliseconds: widget.elapsedMilliseconds,
  );
  LogicTier _tier = LogicTier.starter;
  LogicPuzzle? _puzzle;
  LogicPlacement? _checked;
  LogicScore? _score;
  List<int?> _houses = [];
  List<int?> _pets = [];
  bool _paused = false;
  bool _restored = false;
  bool _temporary = false;
  bool _practice = false;
  int _practiceStep = 0;
  bool _practiceMismatch = false;
  LogicSession? _session;
  LogicSession? _lastResult;
  bool _leaving = false;

  bool get _complete => !_houses.contains(null) && !_pets.contains(null);
  bool get _teaching => _practice && _practiceStep < 2;
  bool get _inForeground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state != AppLifecycleState.resumed) unawaited(_pause());
      },
    );
    _load();
  }

  @override
  void dispose() {
    _trainingTime.stop();
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() => storeSession(() async {
    final active = await widget.store.activeLogic();
    final latest = await widget.store.latestLogicResult();
    if (!mounted) return;
    setState(() {
      _lastResult = latest;
      _temporary = false;
      _practice = false;
      _restored = active != null;
      _paused = _restored;
      if (active == null) {
        _session = null;
        _puzzle = null;
        _trainingTime.restore(null);
      } else {
        _apply(active);
      }
    });
  }, opening: true);

  @override
  void onStorageUnavailable() {
    _session = null;
    _puzzle = null;
    _paused = false;
    _restored = false;
    _practice = false;
    _trainingTime.restore(null);
  }

  void _apply(LogicSession session) {
    if (_puzzle == null || _seed != session.seed || _tier != session.tier) {
      _puzzle = LogicPuzzle.generate(seed: session.seed, tier: session.tier);
    }
    _session = session;
    _trainingTime.restore(session.activeMs);
    _seed = session.seed;
    _tier = session.tier;
    _houses = session.houses;
    _pets = session.pets;
    _score = session.score;
    _checked = session.checked
        ? LogicPlacement(houses: _houses.cast<int>(), pets: _pets.cast<int>())
        : null;
    if (session.completedMs != null) _lastResult = session;
  }

  Future<void> _start({bool next = false}) async {
    final seed = next ? (_seed + 104729 - 1) % LogicPuzzle.maxSeed + 1 : _seed;
    if (!_temporary) {
      await storeSession(() async {
        final session = await widget.store.startLogic(
          seed: seed,
          tier: _tier,
          measureActiveTime: true,
        );
        if (!mounted) return;
        setState(() {
          _apply(session);
          _paused = !_inForeground;
          _restored = false;
        });
        _startClockAfterFrame();
      });
      return;
    }
    final puzzle = LogicPuzzle.generate(seed: seed, tier: _tier);
    setState(() {
      _session = null;
      _trainingTime.restore(null);
      _seed = seed;
      _puzzle = puzzle;
      _houses = List.filled(_tier.count, null);
      _pets = List.filled(_tier.count, null);
      _score = null;
      _checked = null;
      _paused = false;
    });
  }

  void _startPractice() {
    final puzzle = LogicPuzzle.generate(
      seed: practiceSeed,
      tier: LogicTier.starter,
    );
    setState(() {
      _practice = true;
      _practiceStep = 0;
      _practiceMismatch = false;
      _session = null;
      _trainingTime.restore(null);
      _puzzle = puzzle;
      _houses = List.filled(puzzle.tier.count, null);
      _pets = List.filled(puzzle.tier.count, null);
      _paused = false;
      _score = null;
      _checked = null;
    });
  }

  void _exitPractice() => setState(() {
    _practice = false;
    _practiceMismatch = false;
    _puzzle = null;
    _score = null;
    _checked = null;
  });

  bool _practiceLocked(int row, bool isHouse) =>
      _teaching &&
      (row != _puzzle!.clues[_practiceStep].left.index ||
          isHouse != (_practiceStep == 0));

  void _pick(List<int?> previousChoices, int row, int? value) {
    final house = identical(previousChoices, _houses);
    if (value == null ||
        _paused ||
        storageLocked ||
        _practiceLocked(row, house)) {
      return;
    }
    if (_teaching) {
      final clue = _puzzle!.clues[_practiceStep];
      if (value != clue.right.index) {
        setState(() => _practiceMismatch = true);
        FeedbackAudio.outcome(context, correct: false);
        return;
      }
      FeedbackAudio.outcome(context, correct: true);
      _practiceStep++;
      _practiceMismatch = false;
    }
    final choices = List<int?>.of(previousChoices);
    if (value < 0) {
      choices[row] = null;
    } else {
      final previous = choices.indexOf(value);
      if (previous >= 0 && previous != row) {
        choices[previous] = choices[row];
      }
      choices[row] = value;
    }
    _record(
      houses: house ? choices : _houses,
      pets: house ? _pets : choices,
      checked: false,
    );
  }

  Future<void> _record({
    required List<int?> houses,
    required List<int?> pets,
    required bool checked,
  }) async {
    if (_paused || storageLocked) return;
    final session = _session;
    if (session != null) {
      final activeMs = _trainingTime.stop();
      await storeSession(() async {
        final saved = await widget.store.saveLogic(
          session,
          houses: houses,
          pets: pets,
          checked: checked,
          activeMs: activeMs,
        );
        if (!mounted) return;
        setState(() => _apply(saved));
        if (checked && !_paused) _playCheckFeedback();
        if (!checked) _startClockAfterFrame();
      }, retainForRetry: true);
      return;
    }
    setState(() {
      _houses = houses;
      _pets = pets;
      final answer = checked
          ? LogicPlacement(houses: houses.cast<int>(), pets: pets.cast<int>())
          : null;
      _checked = answer;
      _score = answer == null ? null : _puzzle!.score(answer);
    });
    if (checked) _playCheckFeedback();
  }

  void _playCheckFeedback() => FeedbackAudio.play(
    context,
    _score!.solved ? FeedbackCue.complete : FeedbackCue.review,
  );

  void _startClockAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _inForeground &&
          !_paused &&
          _score == null &&
          !storageLocked) {
        _trainingTime.start();
      }
    });
  }

  Future<void> _pause() async {
    if (_puzzle == null || _paused || (_score?.solved ?? false)) return;
    final activeMs = _trainingTime.stop();
    setState(() => _paused = true);
    final session = _session;
    if (session == null ||
        activeMs == null ||
        activeMs == session.activeMs ||
        storageLocked) {
      return;
    }
    await storeSession(() async {
      final saved = await widget.store.saveLogicActiveTime(session, activeMs);
      if (mounted) _session = saved;
    }, retainForRetry: true);
  }

  void _resume() {
    if (!_inForeground || storageLocked) return;
    setState(() {
      _paused = false;
      _restored = false;
    });
    _startClockAfterFrame();
  }

  Future<void> _leave() async {
    if (_leaving || storageBusy) return;
    _leaving = true;
    await _pause();
    if (!mounted) return;
    _leaving = false;
    if (!storageBusy && saveStatus == null) Navigator.of(context).pop();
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
      await widget.store.discardLogic(session);
      if (!mounted) return;
      setState(() {
        _session = null;
        _trainingTime.restore(null);
        _puzzle = null;
        _paused = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = _puzzle;
    return PopScope<void>(
      canPop:
          !storageBusy &&
          (_session?.activeMs == null ||
              _paused ||
              _session?.completedMs != null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(copy.logicTitle),
          actions: [
            if (puzzle != null && !_paused && !(_score?.solved ?? false))
              IconButton(
                tooltip: copy.pause,
                onPressed: storageLocked ? null : _pause,
                icon: const Icon(Icons.pause_rounded),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, viewport) => Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: puzzle != null && !_paused ? 1000 : 540,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (saveStatus case final status?) ...[
                        Semantics(
                          liveRegion: true,
                          child: Text(switch (status) {
                            SessionSaveStatus.changed => copy.storageChanged,
                            SessionSaveStatus.unavailable =>
                              copy.storageUnavailable,
                            SessionSaveStatus.failed => copy.logicSaveFailed,
                          }),
                        ),
                        if (status == SessionSaveStatus.failed)
                          TextButton(
                            onPressed: storageBusy ? null : retryStoredSession,
                            child: Text(copy.retrySavingProgress),
                          )
                        else
                          TextButton(
                            onPressed: storageBusy ? null : _load,
                            child: Text(copy.reloadSession),
                          ),
                        const SizedBox(height: 16),
                      ],
                      if (storageBusy && puzzle == null)
                        const Center(child: CircularProgressIndicator())
                      else if (_paused)
                        _pauseView(copy)
                      else if (puzzle == null)
                        _intro(copy)
                      else
                        KeyedSubtree(
                          key: ValueKey(_teaching ? _practiceStep : 2),
                          child: _board(copy, puzzle, viewport.maxWidth >= 840),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _intro(AppLocalizations copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.home_work_outlined,
                  size: 42,
                  color: colors.onSecondaryContainer,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                copy.logicPremise,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(copy.difficulty, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final tier in LogicTier.values)
              ChoiceChip(
                label: Text(switch (tier) {
                  LogicTier.starter => copy.starter,
                  LogicTier.standard => copy.standard,
                  LogicTier.advanced => copy.advanced,
                }),
                selected: tier == _tier,
                onSelected: storageLocked
                    ? null
                    : (_) => setState(() => _tier = tier),
              ),
          ],
        ),
        const SizedBox(height: 18),
        if (saveStatus == SessionSaveStatus.unavailable)
          OutlinedButton(
            onPressed: storageLocked
                ? null
                : () {
                    setState(() {
                      clearStorageNotice();
                      _temporary = true;
                    });
                    _start();
                  },
            child: Text(copy.logicTemporary),
          )
        else
          FilledButton(
            onPressed: storageLocked ? null : _start,
            child: Text(copy.logicStart),
          ),
        OutlinedButton(
          onPressed: storageLocked ? null : _startPractice,
          child: Text(copy.logicPracticeStart),
        ),
        if (_lastResult case final result?)
          TextButton(
            onPressed: storageLocked
                ? null
                : () => setState(() => _apply(result)),
            child: Text(copy.lastResult),
          ),
      ],
    );
  }

  Widget _pauseView(AppLocalizations copy) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ExcludeSemantics(
          child: Icon(Icons.pause_circle_outline_rounded, size: 48),
        ),
        const SizedBox(height: 16),
        Text(
          copy.paused,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          _restored ? copy.logicRestored : copy.pauseHelp,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 22),
        FilledButton(
          onPressed: storageLocked ? null : _resume,
          child: Text(copy.resume),
        ),
        if (_session != null)
          TextButton(
            onPressed: storageLocked ? null : () => _discard(copy),
            child: Text(copy.discardSession),
          ),
      ],
    );
  }

  Widget _board(AppLocalizations copy, LogicPuzzle puzzle, bool wide) {
    final clues = _clues(copy, puzzle);
    final assignments = _assignments(copy, puzzle);
    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: clues),
              const SizedBox(width: 26),
              Expanded(flex: 6, child: assignments),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [clues, const SizedBox(height: 24), assignments],
          );
  }

  Widget _clues(AppLocalizations copy, LogicPuzzle puzzle) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final checked = _checked;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(copy.logicClues, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: 10),
          for (final clue
              in _teaching ? [puzzle.clues[_practiceStep]] : puzzle.clues)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (checked != null && !checked.satisfies(clue))
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: Icon(
                        Icons.error_outline_rounded,
                        size: 19,
                        color: colors.error,
                        semanticLabel: copy.logicClueMismatch,
                      ),
                    )
                  else
                    const Padding(
                      padding: EdgeInsetsDirectional.only(end: 8, top: 5),
                      child: Icon(Icons.fiber_manual_record, size: 8),
                    ),
                  Expanded(child: Text(_clueText(copy, clue))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _assignments(AppLocalizations copy, LogicPuzzle puzzle) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final score = _score;
    final solved = score?.solved ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(copy.logicAssignments, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: 8),
        if (_practice) ...[
          Text(copy.practiceNote, style: theme.textTheme.labelLarge),
          if (!solved) ...[
            const SizedBox(height: 6),
            Semantics(
              liveRegion: true,
              child: Text(
                _practiceMismatch
                    ? copy.logicPracticeTryAgain
                    : switch (_practiceStep) {
                        0 => copy.logicPracticeHouse,
                        1 => copy.logicPracticePet,
                        _ => copy.logicPracticeContinue,
                      },
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ] else
          Text(
            _temporary ? copy.logicTemporaryHelp : copy.logicSwapHelp,
            style: theme.textTheme.bodyMedium,
          ),
        const SizedBox(height: 14),
        for (var row = 0; row < puzzle.tier.count; row++)
          if (!_teaching || row == puzzle.clues[_practiceStep].left.index)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  border: Border.all(color: colors.outlineVariant),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _person(copy, row),
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 7),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final house = _choice(
                            key: ValueKey('logic-house-$row'),
                            label: copy.logicHouseFor(_person(copy, row)),
                            values: _houses,
                            row: row,
                            names: [
                              for (var i = 0; i < puzzle.tier.count; i++)
                                copy.logicHouse(i + 1),
                            ],
                            locked:
                                solved ||
                                storageLocked ||
                                _practiceLocked(row, true),
                          );
                          final pet = _choice(
                            key: ValueKey('logic-pet-$row'),
                            label: copy.logicPetFor(_person(copy, row)),
                            values: _pets,
                            row: row,
                            names: [
                              for (var i = 0; i < puzzle.tier.count; i++)
                                _pet(copy, i),
                            ],
                            locked:
                                solved ||
                                storageLocked ||
                                _practiceLocked(row, false),
                          );
                          if (_teaching) {
                            return _practiceStep == 0 ? house : pet;
                          }
                          if (MediaQuery.textScalerOf(context).scale(16) > 24 ||
                              constraints.maxWidth < 265) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [house, const SizedBox(height: 8), pet],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: house),
                              const SizedBox(width: 8),
                              Expanded(child: pet),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
        if (score != null) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              _practice
                  ? (solved
                        ? copy.logicPracticeSolved
                        : copy.logicPracticeReview)
                  : solved
                  ? copy.logicSolved(score.points)
                  : copy.logicScore(
                      score.correctEntries,
                      score.totalEntries,
                      score.points,
                    ),
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 10),
        ],
        FilledButton(
          onPressed: storageLocked
              ? null
              : solved
              ? (_practice ? _exitPractice : () => _start(next: true))
              : (_complete
                    ? () => _record(houses: _houses, pets: _pets, checked: true)
                    : null),
          child: Text(
            solved
                ? (_practice ? copy.practiceDone : copy.logicNext)
                : copy.check,
          ),
        ),
        if (_practice && !solved)
          TextButton(onPressed: _exitPractice, child: Text(copy.practiceDone)),
        if (solved && !_practice) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(() => _puzzle = null),
            child: Text(copy.logicSetup),
          ),
        ],
      ],
    );
  }

  Widget _choice({
    required Key key,
    required String label,
    required List<int?> values,
    required int row,
    required List<String> names,
    required bool locked,
  }) {
    final copy = AppLocalizations.of(context);
    Widget named(String value) => Semantics(
      label: copy.logicChoiceLabel(label, value),
      child: ExcludeSemantics(child: Text(value)),
    );
    return InputDecorator(
      decoration: InputDecoration(
        label: ExcludeSemantics(child: Text(label)),
        isDense: true,
        border: const OutlineInputBorder(),
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          onTap: () {
            if (_inForeground && !_paused) _trainingTime.start();
          },
          key: key,
          value: values[row],
          isExpanded: true,
          hint: named(copy.logicChoose),
          selectedItemBuilder: (_) => [
            named(copy.logicClear),
            ...names.map(named),
          ],
          items: [
            DropdownMenuItem(value: -1, child: Text(copy.logicClear)),
            for (var index = 0; index < names.length; index++)
              DropdownMenuItem(value: index, child: Text(names[index])),
          ],
          onChanged: locked ? null : (value) => _pick(values, row, value),
        ),
      ),
    );
  }

  static String _person(AppLocalizations copy, int index) =>
      [copy.logicAvery, copy.logicKai, copy.logicLinh, copy.logicMinh][index];

  static String _pet(AppLocalizations copy, int index) =>
      [copy.logicCat, copy.logicDog, copy.logicRabbit, copy.logicBird][index];

  static String _clueText(AppLocalizations copy, LogicClue clue) {
    String item(LogicItem item) => switch (item.group) {
      LogicGroup.person => _person(copy, item.index),
      LogicGroup.house => copy.logicHouse(item.index + 1),
      LogicGroup.pet => _pet(copy, item.index),
    };
    final left = item(clue.left);
    final right = item(clue.right);
    final anchorOnLeft = clue.left.group == LogicGroup.house;
    if (anchorOnLeft || clue.right.group == LogicGroup.house) {
      final occupant = anchorOnLeft ? right : left;
      final house = anchorOnLeft ? left : right;
      if (clue.kind == LogicClueKind.same) {
        return copy.logicClueAt(occupant, house);
      }
      if (clue.kind == LogicClueKind.different) {
        return copy.logicClueElsewhere(occupant, house);
      }
    }
    return switch (clue.kind) {
      LogicClueKind.same => copy.logicClueSame(left, right),
      LogicClueKind.different => copy.logicClueDifferent(left, right),
      LogicClueKind.before => copy.logicClueBefore(left, right),
      LogicClueKind.beside => copy.logicClueBeside(left, right),
    };
  }
}
