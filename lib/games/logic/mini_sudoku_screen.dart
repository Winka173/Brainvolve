import 'dart:math' as math;

import '../../core/design/skill_palette.dart';
import '../framework/board_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/session_storage_notice.dart';
import '../framework/session_storage_state.dart';
import 'mini_sudoku_rules.dart';
import 'mini_sudoku_session.dart';

enum _Stage { setup, playing, paused, result }

class MiniSudokuScreen extends StatefulWidget {
  const MiniSudokuScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SudokuSessionStore store;

  @override
  State<MiniSudokuScreen> createState() => _MiniSudokuScreenState();
}

class _MiniSudokuScreenState
    extends SessionStorageState<MiniSudokuScreen, SudokuSessionConflict> {
  final _clock = ActiveTrainingClock();
  final _horizontal = ScrollController();
  late final AppLifecycleListener _lifecycle;
  late int _seed = widget.initialSeed;
  var _stage = _Stage.setup;
  var _size = SudokuSize.mini;
  SudokuSession? _active;
  SudokuSession? _latest;
  SudokuRun? _run;
  int? _cell;
  bool _pencil = false;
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
    _clock.stop();
    _horizontal.dispose();
    super.dispose();
  }

  Future<void> _write(Future<void> Function() action, {bool opening = false}) =>
      storeSession(action, opening: opening, retainForRetry: true);

  Future<void> _load() => _write(() async {
    final active = await widget.store.activeSudoku();
    final latest = await widget.store.latestSudoku();
    if (!mounted) return;
    setState(() {
      _active = active;
      _latest = latest;
      _run = active?.replay();
      _clock.restore(active?.activeMs);
      _practice = false;
      _cell = null;
      _pencil = false;
      _stage = active == null ? _Stage.setup : _Stage.paused;
      if (active != null) {
        _size = active.size;
        _seed = active.seed;
      }
    });
  }, opening: true);

  Future<void> _start() => _write(() async {
    final session = await widget.store.startSudoku(seed: _seed, size: _size);
    if (!mounted) return;
    setState(() {
      final fresh =
          session.revision == 0 &&
          session.seed == _seed &&
          session.size == _size;
      _active = session;
      _run = session.replay();
      _size = session.size;
      _seed = session.seed;
      _clock.restore(session.activeMs);
      _practice = false;
      _cell = null;
      _pencil = false;
      _stage = fresh && _foreground ? _Stage.playing : _Stage.paused;
      if (_stage == _Stage.playing) _clock.start();
    });
  });

  void _practiceBoard() {
    setState(() {
      clearStorageNotice();
      _run = SudokuRun(SudokuPuzzle.practice);
      _active = null;
      _cell = _run!.puzzle.givens.indexOf(0);
      _pencil = false;
      _practice = true;
      _stage = _Stage.playing;
    });
  }

  bool get _canEdit =>
      _stage == _Stage.playing &&
      !storageLocked &&
      (_active?.canEdit ?? true) &&
      _cell != null;

  void _number(int digit) {
    if (!_canEdit) return;
    final cell = _cell!;
    final run = _run!;
    if (_pencil && digit > 0) {
      if (run.valueAt(cell) == 0) {
        _move(SudokuMove(SudokuMoveKind.note, cell, digit));
      }
      return;
    }
    if (run.valueAt(cell) != digit) {
      _move(SudokuMove(SudokuMoveKind.place, cell, digit));
    }
  }

  void _hint() {
    if (_canEdit && _run!.valueAt(_cell!) == 0) {
      _move(SudokuMove.hint(_cell!));
    }
  }

  void _move(SudokuMove move) {
    if (_practice) {
      setState(() {
        move.apply(_run!);
        if (_run!.complete) _stage = _Stage.result;
      });
      if (_run!.complete) FeedbackAudio.play(context, FeedbackCue.complete);
      return;
    }
    final previous = _active!;
    final time = _clock.stop()!;
    _write(() async {
      final saved = await widget.store.saveSudoku(
        previous,
        move,
        activeMs: time,
      );
      if (!mounted) return;
      setState(() {
        _run = saved.replay();
        _active = saved.completedMs == null ? saved : null;
        if (_run!.complete) {
          _latest = saved;
          _stage = _Stage.result;
        } else if (_foreground && _stage == _Stage.playing) {
          _clock.start();
        }
      });
      if (_run!.complete && _foreground) {
        FeedbackAudio.play(context, FeedbackCue.complete);
      }
    });
  }

  Future<void> _pause() async {
    if (_stage != _Stage.playing) return;
    final elapsed = _clock.stop();
    setState(() => _stage = _Stage.paused);
    final active = _active;
    if (active == null ||
        elapsed == null ||
        elapsed == active.activeMs ||
        storageLocked) {
      return;
    }
    await _write(() async {
      final saved = await widget.store.saveSudokuTime(active, elapsed);
      if (mounted) _active = saved;
    });
  }

  void _resume() {
    if (!_foreground) return;
    setState(() {
      _stage = _Stage.playing;
      _clock.start();
    });
  }

  Future<void> _leave() async {
    if (_stage != _Stage.playing || storageLocked) return;
    await _pause();
    if (mounted && saveStatus == null) Navigator.pop(context);
  }

  void _setup() {
    setState(() {
      _stage = _Stage.setup;
      _run = null;
      _cell = null;
      _pencil = false;
      _practice = false;
      _clock.restore(null);
    });
  }

  Future<void> _discard(AppLocalizations copy) async {
    final active = _active;
    if (active == null) {
      _setup();
      return;
    }
    final approved = await showDialog<bool>(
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
    if (approved != true || !mounted) return;
    await _write(() async {
      await widget.store.discardSudoku(active);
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
      canPop: !locked && (_stage != _Stage.playing || _active == null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(copy.sudokuTitle),
          actions: [
            if (_stage == _Stage.playing)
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
              constraints: const BoxConstraints(maxWidth: 556),
              child: SingleChildScrollView(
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
                      _Stage.setup => _options(copy, locked),
                      _Stage.playing => [
                        BoardSkin(
                          feel: true,
                          skill: GameSkillScope.maybeOf(context),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: _board(copy, locked),
                          ),
                        ),
                      ],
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

  Widget _heading(String label) => Semantics(
    header: true,
    child: Text(label, style: Theme.of(context).textTheme.headlineSmall),
  );

  List<Widget> _options(AppLocalizations copy, bool locked) => [
    Text(copy.sudokuIntro, style: Theme.of(context).textTheme.titleLarge),
    const SizedBox(height: 20),
    _heading(copy.difficulty),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      children: [
        for (final size in SudokuSize.values)
          ChoiceChip(
            label: Text(copy.sudokuSize(size.side)),
            selected: _size == size,
            onSelected: locked ? null : (_) => setState(() => _size = size),
          ),
      ],
    ),
    const SizedBox(height: 12),
    Text(copy.sudokuScoreHelp),
    const SizedBox(height: 20),
    FilledButton(onPressed: locked ? null : _start, child: Text(copy.start)),
    const SizedBox(height: 8),
    OutlinedButton(
      onPressed: !locked || saveStatus == SessionSaveStatus.unavailable
          ? _practiceBoard
          : null,
      child: Text(copy.tutorial),
    ),
    if (_latest != null)
      TextButton(
        onPressed: locked
            ? null
            : () => setState(() {
                _run = _latest!.replay();
                _stage = _Stage.result;
              }),
        child: Text(copy.lastResult),
      ),
  ];

  List<Widget> _paused(AppLocalizations copy, bool locked) => [
    _heading(copy.paused),
    const SizedBox(height: 8),
    Text(copy.sudokuProgress(_run!.filled, _run!.puzzle.size.cellCount)),
    const SizedBox(height: 16),
    FilledButton(onPressed: locked ? null : _resume, child: Text(copy.resume)),
    TextButton(
      onPressed: locked ? null : () => _discard(copy),
      child: Text(_practice ? copy.practiceDone : copy.discardSession),
    ),
  ];

  List<Widget> _board(AppLocalizations copy, bool locked) {
    final run = _run!;
    final size = run.puzzle.size;
    final canEdit = _canEdit;
    final exhausted = _active?.canEdit == false;
    return [
      if (_practice) Text(copy.practice),
      _heading(copy.sudokuProgress(run.filled, size.cellCount)),
      const SizedBox(height: 8),
      if (_practice) Text(copy.sudokuPracticeHelp),
      if (_cell == null && !_practice) Text(copy.sudokuSelect),
      if (exhausted) ...[
        Text(copy.savedBoardMoveLimit),
        TextButton(
          onPressed: locked ? null : () => _discard(copy),
          child: Text(copy.discardSession),
        ),
      ],
      const SizedBox(height: 8),
      CallbackShortcuts(
        bindings: {
          if (canEdit)
            for (var digit = 1; digit <= size.side; digit++) ...{
              SingleActivator(
                LogicalKeyboardKey(LogicalKeyboardKey.digit0.keyId + digit),
              ): () =>
                  _number(digit),
              SingleActivator(
                LogicalKeyboardKey(LogicalKeyboardKey.numpad0.keyId + digit),
              ): () =>
                  _number(digit),
            },
          if (canEdit)
            const SingleActivator(LogicalKeyboardKey.backspace): () =>
                _number(0),
        },
        child: Focus(
          autofocus: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _grid(copy, run, locked || exhausted),
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var digit = 1; digit <= size.side; digit++)
                    FilledButton.tonal(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(46, 48),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed:
                          canEdit && (!_pencil || run.valueAt(_cell!) == 0)
                          ? () => _number(digit)
                          : null,
                      child: Text(digit.toString()),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilterChip(
                    label: Text(copy.sudokuPencil),
                    selected: _pencil,
                    onSelected: locked || exhausted
                        ? null
                        : (value) => setState(() => _pencil = value),
                  ),
                  TextButton(
                    onPressed: canEdit && run.valueAt(_cell!) != 0
                        ? () => _number(0)
                        : null,
                    child: Text(copy.sudokuClear),
                  ),
                  TextButton(
                    onPressed: canEdit && run.valueAt(_cell!) == 0
                        ? _hint
                        : null,
                    child: Text(copy.sudokuHint),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _grid(AppLocalizations copy, SudokuRun run, bool locked) =>
      LayoutBuilder(
        builder: (context, bounds) {
          final side = run.puzzle.size.side;
          final extent = math.max(
            44.0,
            math.min(56.0, (bounds.maxWidth / side).floorToDouble()),
          );
          final grid = Column(
            children: [
              for (var row = 0; row < side; row++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var column = 0; column < side; column++)
                      _tile(copy, run, row, column, extent, locked),
                  ],
                ),
            ],
          );
          if (extent * side <= bounds.maxWidth) return grid;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(copy.sudokuScroll),
              const SizedBox(height: 8),
              Scrollbar(
                controller: _horizontal,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _horizontal,
                  scrollDirection: Axis.horizontal,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: grid,
                  ),
                ),
              ),
            ],
          );
        },
      );

  Widget _tile(
    AppLocalizations copy,
    SudokuRun run,
    int row,
    int column,
    double extent,
    bool locked,
  ) {
    final size = run.puzzle.size;
    final cell = row * size.side + column;
    final fixed = run.isFixed(cell);
    final conflict = run.hasConflict(cell);
    final value = run.valueAt(cell);
    final notes = run.notesAt(cell).join(', ');
    final chosen = cell == _cell;
    final colors = Theme.of(context).colorScheme;
    final description = switch ((
      fixed,
      conflict,
      value != 0,
      notes.isNotEmpty,
    )) {
      (true, true, _, _) => copy.sudokuFixedConflict(value),
      (true, false, _, _) => copy.sudokuFixed(value),
      (false, true, _, _) => copy.sudokuConflict(value),
      (false, false, true, _) => copy.sudokuDigit(value),
      (false, false, false, true) => copy.sudokuNotes(notes),
      _ => copy.sudokuEmpty,
    };
    void select() => setState(() => _cell = cell);
    final strong =
        GameSkillScope.maybeOf(
          context,
        )?.colors(Theme.of(context).brightness).deep ??
        colors.outline;
    return Semantics(
      label: copy.sudokuCell(row + 1, column + 1, description),
      button: true,
      enabled: !fixed && !locked,
      selected: chosen,
      onTap: !fixed && !locked ? select : null,
      excludeSemantics: true,
      child: SizedBox(
        width: extent,
        height: extent,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            // Box edges are thick and in the skill colour; cell lines are
            // hairlines, so the boxes read at a glance.
            border: Border(
              top: BorderSide(
                width: row % size.boxRows == 0 ? 2.5 : 0.5,
                color: row % size.boxRows == 0 ? strong : colors.outlineVariant,
              ),
              left: BorderSide(
                width: column % size.boxColumns == 0 ? 2.5 : 0.5,
                color: column % size.boxColumns == 0
                    ? strong
                    : colors.outlineVariant,
              ),
              right: column == size.side - 1
                  ? BorderSide(width: 2.5, color: strong)
                  : BorderSide.none,
              bottom: row == size.side - 1
                  ? BorderSide(width: 2.5, color: strong)
                  : BorderSide.none,
            ),
            boxShadow: chosen
                ? [
                    BoxShadow(
                      color: strong.withValues(alpha: .45),
                      blurRadius: 8,
                      blurStyle: BlurStyle.inner,
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: conflict
                ? colors.errorContainer
                : chosen
                ? colors.primaryContainer
                : fixed
                ? colors.surfaceContainerHighest
                : colors.surfaceContainerLow,
            child: InkWell(
              onTap: !fixed && !locked ? select : null,
              child: Center(
                child: value != 0
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          Center(
                            child: Text(
                              value.toString(),
                              style: TextStyle(
                                color: conflict
                                    ? colors.onErrorContainer
                                    : colors.onSurface,
                                fontWeight: fixed
                                    ? FontWeight.w700
                                    : FontWeight.normal,
                              ),
                              maxLines: 1,
                            ),
                          ),
                          if (conflict)
                            Positioned(
                              top: 4,
                              right: 3,
                              child: Icon(
                                Icons.error_outline,
                                size: 12,
                                color: colors.onErrorContainer,
                              ),
                            ),
                        ],
                      )
                    : Text(
                        notes,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          color: colors.onSurfaceVariant,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _result(AppLocalizations copy) {
    final run = _run!;
    return [
      _heading(_practice ? copy.sudokuPracticeSolved : copy.sudokuResult),
      const SizedBox(height: 12),
      if (!_practice) ...[
        Text(
          copy.colorInAppScore(run.points),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        Text(copy.sudokuResultCounts(run.mistakes, run.hints)),
        const SizedBox(height: 16),
      ],
      FilledButton(
        onPressed: () {
          if (!_practice) _seed = _seed % SudokuPuzzle.maxSeed + 1;
          _setup();
        },
        child: Text(_practice ? copy.practiceDone : copy.sequenceNew),
      ),
    ];
  }
}
