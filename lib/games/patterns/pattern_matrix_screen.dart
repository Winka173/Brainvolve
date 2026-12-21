import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../core/design/skill_palette.dart';
import '../framework/board_kit.dart';
import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/round_review_action.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_pause_panel.dart';
import '../framework/session_storage_notice.dart';
import '../framework/session_storage_state.dart';
import 'pattern_matrix_board.dart';
import 'pattern_matrix_rules.dart';
import 'pattern_matrix_session.dart';

enum _Stage { setup, puzzle, paused, result }

class PatternMatrixScreen extends StatefulWidget {
  const PatternMatrixScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.elapsedMilliseconds,
  });

  final int initialSeed;
  final PatternSessionStore store;
  final int Function()? elapsedMilliseconds;

  @override
  State<PatternMatrixScreen> createState() => _PatternMatrixScreenState();
}

class _PatternMatrixScreenState
    extends SessionStorageState<PatternMatrixScreen, PatternSessionConflict> {
  static final _practiceBoard = PatternPuzzle.generate(
    seed: 37,
    tier: PatternTier.starter,
  );

  final _scroll = ScrollController();
  late final AppLifecycleListener _lifecycle;
  late final _trainingTime = ActiveTrainingClock(
    elapsedMilliseconds: widget.elapsedMilliseconds,
  );
  late int _seed = widget.initialSeed;
  _Stage _stage = _Stage.setup;
  PatternTier _tier = PatternTier.starter;
  PatternRun? _run;
  PatternSession? _active;
  PatternSession? _latest;
  PatternResult? _grade;
  bool _restored = false;
  bool _showRules = false;
  bool _leaving = false;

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
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _write(Future<void> Function() action, {bool opening = false}) =>
      storeSession(action, opening: opening, retainForRetry: true);

  Future<void> _load() => _write(() async {
    final active = await widget.store.activePattern();
    final latest = await widget.store.latestPatternResult();
    if (!mounted) return;
    setState(() {
      _latest = latest;
      _grade = null;
      _active = active;
      _trainingTime.restore(active?.activeMs);
      _run = active?.replay();
      _restored = active != null;
      _stage = active == null ? _Stage.setup : _Stage.paused;
      if (active != null) {
        _tier = active.tier;
        _seed = active.seed;
      }
    });
    _top();
  }, opening: true);

  void _top() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _practice() {
    setState(() {
      _trainingTime.restore(null);
      _run = null;
      _grade = null;
      _showRules = true;
      _stage = _Stage.puzzle;
    });
    _top();
  }

  Future<void> _start() => _write(() async {
    final session = await widget.store.startPattern(
      seed: _seed,
      tier: _tier,
      measureActiveTime: true,
    );
    if (!mounted) return;
    setState(() {
      _restored =
          session.revision != 0 ||
          session.seed != _seed ||
          session.tier != _tier ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed;
      _seed = session.seed;
      _tier = session.tier;
      _active = session;
      _trainingTime.restore(session.activeMs);
      _run = session.replay();
      _grade = null;
      _showRules = false;
      _stage = _restored ? _Stage.paused : _Stage.puzzle;
      _startPuzzleTime();
    });
    _top();
  });

  void _select(int selection) {
    if (_stage != _Stage.puzzle || storageLocked || _grade != null) return;
    if (_run == null) {
      setState(() => _grade = PatternRun.grade(_practiceBoard, selection));
      FeedbackAudio.outcome(context, correct: _grade!.correct);
      return;
    }
    final active = _active!;
    final activeMs = _trainingTime.stop();
    _write(() async {
      final saved = await widget.store.savePattern(
        active,
        selection,
        activeMs: activeMs,
      );
      if (!mounted) return;
      setState(() {
        _active = saved.completedMs == null ? saved : null;
        if (saved.completedMs != null) _latest = saved;
        _grade = _run!.submit(selection);
      });
      if (_stage == _Stage.puzzle) {
        FeedbackAudio.outcome(context, correct: _grade!.correct);
      }
    });
  }

  void _startPuzzleTime() {
    if (_stage == _Stage.puzzle && _grade == null) _trainingTime.start();
  }

  void _move(_Stage stage) {
    setState(() {
      _stage = stage;
      _startPuzzleTime();
    });
    _top();
  }

  Future<void> _pause() async {
    if (_stage != _Stage.puzzle) return;
    final activeMs = _trainingTime.stop();
    _restored = false;
    _move(_Stage.paused);
    final active = _active;
    if (active == null ||
        activeMs == null ||
        activeMs == active.activeMs ||
        storageLocked) {
      return;
    }
    await _write(() async {
      final saved = await widget.store.savePatternActiveTime(active, activeMs);
      if (mounted) _active = saved;
    });
  }

  void _resume() {
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _restored = false;
      _move(_Stage.puzzle);
    }
  }

  Future<void> _leave() async {
    if (_leaving || storageLocked || _stage != _Stage.puzzle) return;
    _leaving = true;
    await _pause();
    if (!mounted) return;
    _leaving = false;
    if (saveStatus == null) Navigator.pop(context);
  }

  void _advance() {
    _grade = null;
    _move(
      _run == null
          ? _Stage.setup
          : _run!.complete
          ? _Stage.result
          : _Stage.puzzle,
    );
    if (_stage == _Stage.result) {
      FeedbackAudio.play(context, FeedbackCue.complete);
    }
  }

  Future<void> _discard(AppLocalizations copy) async {
    final active = _active;
    if (active == null) return;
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
      await widget.store.discardPattern(active);
      if (!mounted) return;
      _active = null;
      _trainingTime.restore(null);
      _run = null;
      _grade = null;
      _move(_Stage.setup);
    });
  }

  Widget _reviewAction(AppLocalizations copy, bool locked) => RoundReviewAction(
    outcome: switch (_grade) {
      final g? => g.correct ? RoundOutcome.right : RoundOutcome.wrong,
      null => null,
    },
    title: switch (_grade) {
      final g? => g.correct ? copy.praise1 : copy.miss1,
      null => null,
    },
    button: FilledButton(
      // Enter or Space carries on from the feedback sheet.
      autofocus: true,
      onPressed: locked ? null : _advance,
      child: Text(
        _run == null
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
    final locked = storageLocked;
    return PopScope<void>(
      canPop: !locked && (_stage != _Stage.puzzle || _active?.activeMs == null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(copy.patternTitle),
          actions: [
            if (_stage == _Stage.puzzle)
              IconButton(
                tooltip: copy.pause,
                onPressed: locked ? null : _pause,
                icon: const Icon(Icons.pause_circle_outline),
              ),
          ],
        ),
        bottomNavigationBar: _stage == _Stage.puzzle && _grade != null
            ? _reviewAction(copy, locked)
            : null,
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 890),
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (storageBusy)
                      LinearProgressIndicator(
                        semanticsLabel: copy.loadingSession,
                      ),
                    if (saveStatus case final status?)
                      _panel(
                        SessionStorageNotice(
                          status: status,
                          reload: _load,
                          retry: retryStoredSession,
                        ),
                      ),
                    switch (_stage) {
                      _Stage.setup => _setup(copy, locked),
                      _Stage.puzzle => BoardSkin(
                        feel: true,
                        skill: GameSkillScope.maybeOf(context),
                        child: _puzzle(copy, locked),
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

  Widget _heading(String text) => Semantics(
    header: true,
    child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
  );

  Widget _panel(Widget child) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: child,
    );
  }

  Widget _setup(AppLocalizations copy, bool locked) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 540),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            copy.patternIntro,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 22),
          _panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _heading(copy.difficulty),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tier in PatternTier.values)
                      ChoiceChip(
                        label: Text(switch (tier) {
                          PatternTier.starter => copy.starter,
                          PatternTier.standard => copy.standard,
                          PatternTier.advanced => copy.advanced,
                        }),
                        selected: tier == _tier,
                        onSelected: locked
                            ? null
                            : (_) => setState(() => _tier = tier),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(copy.patternTier(_tier.rounds, _tier.attributes)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: locked ? null : _start,
            child: Text(copy.patternStart),
          ),
          OutlinedButton(
            onPressed: locked ? null : _practice,
            child: Text(copy.practice),
          ),
          if (_latest != null)
            TextButton(
              onPressed: locked
                  ? null
                  : () {
                      _run = _latest!.replay();
                      _move(_Stage.result);
                    },
              child: Text(copy.lastResult),
            ),
        ],
      ),
    ),
  );

  Widget _puzzle(AppLocalizations copy, bool locked) {
    final grade = _grade;
    final puzzle = grade?.puzzle ?? _run?.puzzle ?? _practiceBoard;
    final round = _run == null ? 1 : _run!.answered + (grade == null ? 1 : 0);
    final board = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 430),
      child: PatternBoard(puzzle: puzzle, reveal: grade != null),
    );
    final answers = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _options(copy, puzzle, grade, locked),
        if (grade != null) ...[
          const SizedBox(height: 12),
          _feedback(copy, grade),
        ],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _run == null
              ? copy.practiceNote
              : copy.roundLabel(round, _tier.rounds),
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 5),
        _heading(copy.patternChoose),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth >= 690
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: board),
                    const SizedBox(width: 24),
                    Expanded(child: answers),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: board),
                    const SizedBox(height: 16),
                    answers,
                  ],
                ),
        ),
        const SizedBox(height: 12),
        if (grade == null) ...[
          TextButton.icon(
            onPressed: () => setState(() => _showRules = !_showRules),
            icon: Icon(_showRules ? Icons.expand_less : Icons.expand_more),
            label: Text(copy.patternRules),
          ),
          if (_showRules)
            _panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(copy.patternSymbolCycle),
                  Text(copy.patternCountCycle),
                  if (puzzle.usesMark) Text(copy.patternMarkCycle),
                  const SizedBox(height: 9),
                  for (final rule in puzzle.tier.operators)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(_rule(copy, rule)),
                    ),
                  if (puzzle.tier == PatternTier.advanced) ...[
                    const SizedBox(height: 8),
                    Text(copy.patternNumberNote),
                  ],
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _options(
    AppLocalizations copy,
    PatternPuzzle puzzle,
    PatternResult? grade,
    bool locked,
  ) => LayoutBuilder(
    builder: (context, constraints) {
      final colors = Theme.of(context).colorScheme;
      final width = (constraints.maxWidth - 8) / 2;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (index, tile) in puzzle.options.indexed)
            SizedBox(
              width: width,
              child: OutlinedButton(
                key: ValueKey('pattern-option-$index'),
                onPressed: locked || grade != null
                    ? null
                    : () => _select(index),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(6),
                  disabledBackgroundColor: grade == null
                      ? null
                      : index == puzzle.answerIndex
                      ? colors.primaryContainer
                      : index == grade.selection
                      ? colors.errorContainer
                      : colors.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Semantics(
                  label: copy.patternOption(
                    _letter(index),
                    describePatternTile(copy, tile, puzzle.usesMark),
                  ),
                  excludeSemantics: true,
                  child: Row(
                    children: [
                      Flexible(
                        flex: 2,
                        child: Text(
                          _letter(index),
                          style: TextStyle(color: colors.onSurface),
                        ),
                      ),
                      Expanded(
                        flex: 5,
                        child: SizedBox(
                          height: 42,
                          child: PatternGlyphs(
                            tile: tile,
                            color: colors.onSurface,
                            usesMark: puzzle.usesMark,
                          ),
                        ),
                      ),
                      if (grade != null && index == puzzle.answerIndex)
                        Icon(
                          CandyIcons.check,
                          size: 18,
                          color: colors.onSurface,
                        )
                      else if (grade != null && index == grade.selection)
                        Icon(
                          CandyIcons.cross,
                          size: 18,
                          color: colors.onSurface,
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget _feedback(AppLocalizations copy, PatternResult grade) {
    final names = [copy.patternSymbol, copy.patternCount, copy.patternMark];
    return _panel(
      Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              grade.correct
                  ? copy.patternCorrect
                  : copy.patternAnswer(_letter(grade.puzzle.answerIndex)),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(grade.puzzle.columns ? copy.patternDown : copy.patternAcross),
            for (final (index, rule) in grade.puzzle.operators.indexed)
              Text(copy.patternRuleLine(names[index], _rule(copy, rule))),
          ],
        ),
      ),
    );
  }

  Widget _paused(AppLocalizations copy, bool locked) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: SessionPausePanel(
        message: _restored
            ? copy.patternRestored(_run!.answered)
            : copy.pauseHelp,
        locked: locked,
        onResume: _resume,
        onDiscard: _active != null ? () => _discard(copy) : null,
      ),
    ),
  );

  Widget _result(AppLocalizations copy) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heading(copy.summary),
          const SizedBox(height: 16),
          _panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(copy.sessionScore),
                Text(
                  copy.scoreCount(_run!.points, 100),
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                Text(copy.patternScore(_run!.correct, _run!.tier.rounds)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              _seed = (_seed - 1 + 95917) % PatternPuzzle.maxSeed + 1;
              _move(_Stage.setup);
            },
            child: Text(copy.repeat),
          ),
        ],
      ),
    ),
  );

  String _letter(int index) => String.fromCharCode(65 + index);

  String _rule(AppLocalizations copy, PatternOperator rule) => switch (rule) {
    PatternOperator.same => copy.patternSame,
    PatternOperator.forward => copy.patternForward,
    PatternOperator.backward => copy.patternBackward,
    PatternOperator.add => copy.patternAdd,
    PatternOperator.subtract => copy.patternSubtract,
  };
}
