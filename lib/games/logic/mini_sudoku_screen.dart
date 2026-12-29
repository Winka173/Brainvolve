import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/buffered_round_input.dart';
import '../framework/game_definition.dart';
import '../framework/play/play.dart';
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

  bool get _open =>
      _stage == _Stage.playing &&
      !_run!.complete &&
      (_active?.canEdit ?? _practice);

  /// What a key does to the cell it was pressed for, as text: taps wait in
  /// line while the one before is saved.
  static String _entry(int cell, int digit, bool pencil) =>
      '$cell $digit ${pencil ? 1 : 0}';
  static const _hintDigit = -1;

  bool _can(String entry) {
    final [cell, digit, pencil] = entry.split(' ').map(int.parse).toList();
    final run = _run!;
    if (!_open || run.isFixed(cell)) return false;
    final value = run.valueAt(cell);
    return digit == _hintDigit || pencil == 1 && digit > 0
        ? value == 0
        : value != digit;
  }

  void _enter(String entry) {
    if (storageLocked || !_can(entry)) return;
    final [cell, digit, pencil] = entry.split(' ').map(int.parse).toList();
    _move(
      digit == _hintDigit
          ? SudokuMove.hint(cell)
          : pencil == 1 && digit > 0
          ? SudokuMove(SudokuMoveKind.note, cell, digit)
          : SudokuMove(SudokuMoveKind.place, cell, digit),
    );
  }

  void _move(SudokuMove move) {
    if (_practice) {
      setState(() {
        move.apply(_run!);
      });
      if (_run!.complete) FeedbackAudio.outcome(context, correct: true);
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
        } else if (_foreground && _stage == _Stage.playing) {
          _clock.start();
        }
      });
      if (_run!.complete && _foreground) {
        FeedbackAudio.outcome(context, correct: true);
      }
    });
  }

  Future<void> _pause() async {
    if (_stage != _Stage.playing || _run!.complete) return;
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
    final confirmed = await confirmPlay(
      context,
      title: copy.discardTitle,
      body: copy.quitBody,
      stay: MaterialLocalizations.of(context).cancelButtonLabel,
      go: copy.discardSession,
    );
    if (!confirmed || !mounted) return;
    await _write(() async {
      await widget.store.discardSudoku(active);
      if (!mounted) return;
      _active = null;
      _setup();
    });
  }

  void _finish() {
    if (_practice) {
      _setup();
    } else {
      setState(() => _stage = _Stage.result);
      FeedbackAudio.play(context, FeedbackCue.complete);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final locked = storageLocked;
    return PlayStages(
      skill: SkillAxis.logic,
      canPop: !locked && (_stage != _Stage.playing || _active == null),
      onLeave: _leave,
      onPause: _stage == _Stage.playing && !_run!.complete && !locked
          ? _pause
          : null,
      child: switch (_stage) {
        _Stage.setup => PlaySetup(
          title: copy.sudokuTitle,
          rule: copy.sudokuIntro,
          notice: _notice(),
          locked: locked,
          onStart: _start,
          onTutorial: !locked || saveStatus == SessionSaveStatus.unavailable
              ? _practiceBoard
              : null,
          onLastResult: _latest == null
              ? null
              : () => setState(() {
                  _run = _latest!.replay();
                  _stage = _Stage.result;
                }),
          children: [
            Text(
              copy.difficulty,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final size in SudokuSize.values)
                  ChoiceChip(
                    label: Text(copy.sudokuSize(size.side)),
                    selected: _size == size,
                    onSelected: locked
                        ? null
                        : (_) => setState(() => _size = size),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            PlayText(copy.sudokuScoreHelp),
          ],
        ),
        _Stage.playing => _board(copy, locked),
        _Stage.paused => PlayPause(
          title: copy.sudokuTitle,
          message: copy.sudokuProgress(
            _run!.filled,
            _run!.puzzle.size.cellCount,
          ),
          notice: _notice(),
          onResume: locked ? null : _resume,
          onLeave: locked ? null : () => Navigator.maybePop(context),
          onDiscard: locked ? null : () => _discard(copy),
          discardLabel: _practice ? copy.practiceDone : null,
          rules: [copy.sudokuIntro, copy.sudokuScoreHelp],
        ),
        _Stage.result => _result(copy),
      },
    );
  }

  Widget? _notice() =>
      playNotice(status: saveStatus, reload: _load, retry: retryStoredSession);

  Widget _board(AppLocalizations copy, bool locked) {
    final run = _run!;
    final size = run.puzzle.size;
    final done = run.complete;
    final exhausted = _active?.canEdit == false;
    final ask = PlayAsk(
      copy.sudokuSelect,
      note: _practice ? copy.sudokuPracticeHelp : null,
    );
    // Nine digits and the eraser stand in two rows.
    final rows = size.side > 6 ? 2 : 1;
    return PlayFrame(
      round: (_seed, _practice),
      hud: PlayHud(
        onPause: locked || done ? null : _pause,
        progress: run.filled / size.cellCount,
        figure: '${run.filled}/${size.cellCount}',
        figureLabel: copy.sudokuProgress(run.filled, size.cellCount),
      ),
      ask: done ? PlayAsk(copy.gridSolved) : ask,
      asks: [ask, PlayAsk(copy.gridSolved)],
      minBoard: PlayCells.least(size.side) + rows * 64 + 10,
      boardPad: size.side > 6 ? 4 : 16,
      board: BufferedRoundInput(
        run: PlayTurn(round: 0, can: _can),
        send: locked ? null : _enter,
        builder: (context, queue) => _SudokuBoard(
          run: run,
          selected: done ? null : _cell,
          pencil: _pencil,
          can: _can,
          open: _open,
          onSelect: (cell) => setState(() => _cell = cell),
          onEnter: (cell, digit) => queue(_entry(cell, digit, _pencil)),
        ),
      ),
      action: _Tools(
        pencil: _pencil,
        onPencil: _open ? (value) => setState(() => _pencil = value) : null,
        onHint:
            !locked && _cell != null && _can(_entry(_cell!, _hintDigit, false))
            ? () => _enter(_entry(_cell!, _hintDigit, false))
            : null,
      ),
      verdict: done ? true : null,
      said: done ? saidVerdict(context, true, copy.gridSolved) : null,
      hold: 1700,
      next: PlayNext(
        label: _practice ? copy.practiceDone : copy.viewResults,
        auto: !_practice,
        go: locked ? null : _finish,
      ),
      notice: exhausted
          ? Column(
              children: [
                ?_notice(),
                PlayText(copy.savedBoardMoveLimit),
                TextButton(
                  onPressed: locked ? null : () => _discard(copy),
                  child: Text(copy.discardSession),
                ),
              ],
            )
          : _notice(),
    );
  }

  Widget _result(AppLocalizations copy) {
    final run = _run!;
    return PlayResult(
      title: copy.sudokuResult,
      onBack: () => Navigator.maybePop(context),
      figure: copy.scoreCount(run.points, 100),
      marks: const [true],
      total: 1,
      lines: [
        copy.sessionScore,
        copy.sudokuResultCounts(run.mistakes, run.hints),
      ],
      buttons: [
        FilledButton(
          onPressed: () {
            _seed = _seed % SudokuPuzzle.maxSeed + 1;
            _setup();
          },
          child: Text(copy.sequenceNew, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}

/// Pencil marks and the hint, on one line under the keys.
class _Tools extends StatelessWidget {
  const _Tools({
    required this.pencil,
    required this.onPencil,
    required this.onHint,
  });

  final bool pencil;
  final ValueChanged<bool>? onPencil;
  final VoidCallback? onHint;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    PadKey tool(
      IconData icon,
      String text, {
      required VoidCallback? onTap,
      bool? selected,
    }) => PadKey(
      label: text,
      selected: selected,
      look: selected ?? false ? PieceLook.lit : PieceLook.idle,
      face: PlayTone.plain,
      onTap: onTap,
      child: (ink) => Row(
        children: [
          const SizedBox(width: 12),
          Icon(icon, size: 24, color: ink),
          Expanded(child: PieceText(text, color: ink, size: 18)),
        ],
      ),
    );
    return Center(
      heightFactor: 1,
      child: SizedBox(
        height: 58,
        child: PlayPad(
          most: 460,
          direction: Directionality.of(context),
          rows: [
            [
              tool(
                Icons.edit_rounded,
                copy.sudokuPencil,
                selected: pencil,
                onTap: onPencil == null ? null : () => onPencil!(!pencil),
              ),
              tool(
                Icons.lightbulb_outline_rounded,
                copy.sudokuHint,
                onTap: onHint,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SudokuBoard extends StatelessWidget {
  const _SudokuBoard({
    required this.run,
    required this.selected,
    required this.pencil,
    required this.open,
    required this.can,
    required this.onSelect,
    required this.onEnter,
  });

  final SudokuRun run;
  final int? selected;
  final bool pencil, open;
  final bool Function(String entry) can;
  final ValueChanged<int> onSelect;
  final void Function(int cell, int digit) onEnter;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final size = run.puzzle.size;
    final side = size.side;
    final cell = selected;
    PadKey key(int digit) => PadKey(
      text: digit == 0 ? null : '$digit',
      icon: digit == 0 ? Icons.backspace_rounded : null,
      label: digit == 0 ? copy.sudokuClear : null,
      face: digit == 0 ? PlayTone.plain : null,
      onTap:
          cell != null &&
              open &&
              can(_MiniSudokuScreenState._entry(cell, digit, pencil))
          ? () => onEnter(cell, digit)
          : null,
    );
    final keys = [
      for (var digit = 1; digit <= side; digit++) key(digit),
      key(0),
    ];
    return BoardAndPad(
      padHeight: side > 6 ? 124 : 62,
      board: PlayCells(
        rows: side,
        columns: side,
        boardLabel: copy.gridBoard(side, side),
        cell: (i) => _cell(run, i),
        label: (i) => copy.sudokuCell(
          i ~/ side + 1,
          i % side + 1,
          _describe(copy, run, i),
        ),
        selected: cell,
        solved: run.complete,
        // Only what clashes is marked; other mistakes are for the player.
        verdict: (i) => !run.complete && run.hasConflict(i) ? false : null,
        overlay: (pitch) => CellBorders.on(
          tone,
          group: [
            for (var i = 0; i < size.cellCount; i++)
              size.boxAt(i ~/ side, i % side),
          ],
          columns: side,
          pitch: pitch,
        ),
        enabled: (i) => !run.isFixed(i),
        onTap: open ? onSelect : null,
        onKey: (key) {
          final digit =
              key == LogicalKeyboardKey.backspace ||
                  key == LogicalKeyboardKey.delete
              ? 0
              : int.tryParse(NumberStage.digitOf(key) ?? '');
          if (cell == null || digit == null || digit > side || !open) {
            return false;
          }
          onEnter(cell, digit);
          return true;
        },
      ),
      pad: (beside) => Padding(
        padding: EdgeInsets.symmetric(horizontal: side > 6 ? 12 : 0),
        child: PlayPad(
          most: side > 6 ? 460 : 440,
          gap: 6,
          face: tone.faces.first,
          rows: side > 6 ? [keys.sublist(0, 5), keys.sublist(5)] : [keys],
        ),
      ),
    );
  }

  static PlayCell _cell(SudokuRun run, int i) {
    final value = run.valueAt(i);
    final size = run.puzzle.size.side > 6 ? .74 : .62;
    if (run.isFixed(i)) {
      return PlayCell.given(
        content: (ink) => CellText('$value', ink, size: size),
      );
    }
    final notes = run.notesAt(i);
    return PlayCell(
      value: value == 0 && notes.isNotEmpty ? notes.join() : value,
      content: value != 0
          ? (ink) => CellText('$value', ink, size: size)
          : notes.isEmpty
          ? null
          : (ink) => _Notes(notes, run.puzzle.size, ink),
    );
  }

  static String _describe(AppLocalizations copy, SudokuRun run, int cell) {
    final value = run.valueAt(cell);
    final notes = run.notesAt(cell).join(', ');
    return switch ((run.isFixed(cell), run.hasConflict(cell), value != 0)) {
      (true, true, _) => copy.sudokuFixedConflict(value),
      (true, false, _) => copy.sudokuFixed(value),
      (false, true, _) => copy.sudokuConflict(value),
      (false, false, true) => copy.sudokuDigit(value),
      _ => notes.isEmpty ? copy.sudokuEmpty : copy.sudokuNotes(notes),
    };
  }
}

/// Small digits on a little grid of their own: each has its place, and the
/// places still free show as dots while the cell has room for them.
class _Notes extends StatelessWidget {
  const _Notes(this.notes, this.size, this.ink);

  final Set<int> notes;
  final SudokuSize size;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    // Nine places are too small to read, so a few notes share four.
    final few = size.side > 6 && notes.length <= 4;
    final places = few
        ? (notes.toList()..sort())
        : [for (var digit = 1; digit <= size.side; digit++) digit];
    final across = size.side > 4 && !few ? 3 : 2;
    final down = few ? 2 : (size.side / across).ceil();
    return LayoutBuilder(
      builder: (context, box) {
        final step = math.min(
          box.maxWidth / across,
          box.maxHeight / math.max(down, across),
        );
        final digit = math.min(24.0, step * (size.side > 6 ? 1.05 : .72));
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var row = 0; row < down; row++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  textDirection: TextDirection.ltr,
                  children: [
                    for (var column = 0; column < across; column++)
                      SizedBox.square(
                        dimension: step,
                        child: _note(
                          context,
                          places.elementAtOrNull(row * across + column),
                          digit,
                          dots: size.side <= 6 && step >= 16,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget? _note(
    BuildContext context,
    int? digit,
    double height, {
    required bool dots,
  }) {
    if (notes.contains(digit)) {
      return Center(
        child: Text(
          '$digit',
          textScaler: TextScaler.noScaling,
          style: playText(
            context,
            height,
            display: true,
            color: ink,
            height: 1,
          ),
        ),
      );
    }
    if (!dots || digit == null) return null;
    return Center(
      child: SizedBox.square(
        dimension: 4,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ink.withValues(alpha: .3),
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
