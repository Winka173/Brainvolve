import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/shake_to_undo.dart';
import 'grid_puzzle.dart';

/// What one game supplies to draw its grid.
final class GridLook<P extends GridPuzzle> {
  const GridLook({
    required this.cell,
    required this.cellLabel,
    this.top,
    this.bottom,
    this.left,
    this.right,
    this.overlay,
    this.valueLabel,
    this.lineDone,
    this.conflict,
  });

  /// What a cell shows; the board adds selection, hints and verdicts.
  final PlayCell Function(PlayTone tone, P puzzle, int cell, int value) cell;

  /// What a screen reader hears for a cell.
  final String Function(AppLocalizations copy, P puzzle, int cell, int value)
  cellLabel;

  /// Clue text beside each column (top, bottom) or row (left, right).
  final List<String> Function(P puzzle)? top;
  final List<String> Function(P puzzle)? bottom;
  final List<String> Function(P puzzle)? left;
  final List<String> Function(P puzzle)? right;

  /// Painted over the grid (distance between cells given), e.g. signs or
  /// cage borders.
  final CustomPainter Function(PlayTone tone, P puzzle, double pitch)? overlay;

  /// Labels for the value keys of pad input (value 0 clears).
  final String Function(int value)? valueLabel;

  /// Whether row (`row: true`) or column [index] already meets its clue;
  /// its clue then fades.
  final bool Function(
    P puzzle,
    List<int> cells,
    int index, {
    required bool row,
  })?
  lineDone;

  /// A plain reason the current grid breaks a rule, or null.
  final String? Function(AppLocalizations copy, P puzzle, List<int> cells)?
  conflict;
}

/// Hint progress for a puzzle: 0 none, 1 row shown, 2 cell shown.
final _hints = Expando<ValueNotifier<(int, int?)>>();

ValueNotifier<(int, int?)> _hintFor(GridPuzzle p) =>
    _hints[p] ??= ValueNotifier((0, null));

/// The first player cell that is not right yet, or null.
int? _firstWrong(GridPuzzleRun run) {
  final p = run.puzzle;
  for (var i = 0; i < p.rows * p.cols; i++) {
    if (!run.isGiven(i) && !run.cellRight(i)) return i;
  }
  return null;
}

/// The shared board on the play frame: the grid with its clues, a line for
/// hints and broken rules, value keys for pad input, and Check, Undo,
/// Restart and Hint below. [solved] may show something over a solved grid;
/// the player then moves on by hand.
PlayRound gridPuzzleRound<P extends GridPuzzle>(
  BuildContext context,
  GridPuzzleRun<P> run,
  ValueChanged<String>? act,
  GridLook<P> look, {
  required String prompt,
  Widget? solved,
}) {
  final copy = AppLocalizations.of(context);
  final asks = [
    PlayAsk(prompt),
    PlayAsk(copy.gridSolved),
    PlayAsk(copy.gridChecked),
  ];
  VoidCallback? press(String action) =>
      act == null || !run.canApply(action) ? null : () => act(action);
  final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
  return PlayRound(
    ask: !run.reviewing
        ? asks[0]
        : run.correct
        ? asks[1]
        : asks[2],
    asks: asks,
    minBoard:
        (run.input == GridInput.pad ? 110 : 56) +
        (look.top == null ? 0 : 40) +
        (large ? 40 : 0) +
        PlayCells.least(run.puzzle.rows),
    hold: 1500,
    auto: solved == null,
    action: FilledButton(
      onPressed: press(GridPuzzleRun.checkAction),
      child: Text(copy.gridCheck, textAlign: TextAlign.center),
    ),
    extras: Wrap(
      alignment: WrapAlignment.spaceEvenly,
      spacing: 4,
      children: [
        TextButton(
          onPressed: press(GridPuzzleRun.undoAction),
          child: _iconLabel(Icons.undo_rounded, copy.gridUndo, large),
        ),
        TextButton(
          onPressed: press(GridPuzzleRun.restartAction),
          child: _iconLabel(Icons.restart_alt_rounded, copy.gridRestart, large),
        ),
        _HintButton(run: run, send: run.reviewing ? null : act),
      ],
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => ShakeToUndo(
        // Shaking the phone undoes the last edit, like the Undo button.
        onShake: act == null ? null : () => queue(GridPuzzleRun.undoAction),
        child: _GridBoard<P>(
          run: run,
          look: look,
          send: run.reviewing ? null : queue,
          solved: solved,
        ),
      ),
    ),
  );
}

Widget _iconLabel(IconData icon, String text, bool large) => Row(
  mainAxisSize: MainAxisSize.min,
  spacing: 6,
  children: [
    if (!large) Icon(icon, size: 22),
    Flexible(child: Text(text)),
  ],
);

class _GridBoard<P extends GridPuzzle> extends StatelessWidget {
  const _GridBoard({
    required this.run,
    required this.look,
    required this.send,
    required this.solved,
  });

  final GridPuzzleRun<P> run;
  final GridLook<P> look;
  final ValueChanged<String>? send;
  final Widget? solved;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final p = run.puzzle;
    final done = look.lineDone;
    final pad = run.input == GridInput.pad;
    return ValueListenableBuilder<(int, int?)>(
      valueListenable: _hintFor(p),
      builder: (context, hint, _) {
        final (step, target) = hint;
        final reason = run.reviewing
            ? null
            : look.conflict?.call(copy, p, run.cells);
        final row = target == null ? 0 : target ~/ p.cols;
        final words = run.reviewing
            ? null
            : target == null
            ? reason
            : step == 1
            ? copy.gridHintRow(row + 1)
            : copy.gridHintCell(row + 1, target % p.cols + 1);
        final grid = PlayCells(
          rows: p.rows,
          columns: p.cols,
          boardLabel: copy.gridBoard(p.rows, p.cols),
          cell: (i) => look.cell(tone, p, i, run.cells[i]),
          label: (i) => look.cellLabel(copy, p, i, run.cells[i]),
          selected: run.selected,
          hinted: run.reviewing || target == null
              ? const {}
              : step == 1
              ? {for (var c = 0; c < p.cols; c++) row * p.cols + c}
              : {target},
          solved: run.correct,
          verdict: run.reviewing && !run.correct
              ? (i) => run.isGiven(i) ? null : run.cellRight(i)
              : null,
          top: look.top?.call(p),
          bottom: look.bottom?.call(p),
          left: look.left?.call(p),
          right: look.right?.call(p),
          rowDone: done == null
              ? null
              : (r) => done(p, run.cells, r, row: true),
          columnDone: done == null
              ? null
              : (c) => done(p, run.cells, c, row: false),
          overlay: look.overlay == null
              ? null
              : (pitch) => look.overlay!(tone, p, pitch),
          enabled: (i) => !run.isGiven(i),
          onTap: send == null
              ? null
              : (i) => send!(GridPuzzleRun.cellAction(i)),
          onKey: (key) {
            final digit =
                key == LogicalKeyboardKey.backspace ||
                    key == LogicalKeyboardKey.delete
                ? 0
                : int.tryParse(key.keyLabel);
            if (!pad || send == null || digit == null || digit >= p.states) {
              return false;
            }
            send!(GridPuzzleRun.valueAction(digit));
            return true;
          },
        );
        return Column(
          children: [
            Expanded(
              child: solved == null || !run.correct
                  ? grid
                  : Stack(
                      children: [
                        Positioned.fill(child: grid),
                        Positioned.fill(child: solved!),
                      ],
                    ),
            ),
            // Two lines are kept free, so a hint moves nothing.
            BoardNote(words),
            if (pad)
              SizedBox(
                height: 56,
                child: PlayPad(
                  most: 440,
                  gap: 6,
                  face: tone.face(run.round),
                  rows: [
                    [
                      for (var v = 1; v < p.states; v++)
                        PadKey(
                          text: look.valueLabel?.call(v) ?? '$v',
                          onTap:
                              send == null ||
                                  !run.canApply(GridPuzzleRun.valueAction(v))
                              ? null
                              : () => send!(GridPuzzleRun.valueAction(v)),
                        ),
                      PadKey(
                        icon: Icons.backspace_rounded,
                        label: copy.gridErase,
                        face: PlayTone.plain,
                        onTap:
                            send == null ||
                                !run.canApply(GridPuzzleRun.valueAction(0))
                            ? null
                            : () => send!(GridPuzzleRun.valueAction(0)),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Hints in three steps: which row to look at, which cell, then the answer
/// for that cell (entered through the normal actions).
class _HintButton extends StatelessWidget {
  const _HintButton({required this.run, required this.send});

  final GridPuzzleRun run;
  final ValueChanged<String>? send;

  @override
  Widget build(BuildContext context) => BufferedRoundInput(
    run: run,
    send: send,
    builder: (context, queue) => ValueListenableBuilder<(int, int?)>(
      valueListenable: _hintFor(run.puzzle),
      builder: (context, hint, _) {
        final copy = AppLocalizations.of(context);
        return TextButton(
          onPressed: send == null ? null : () => _next(context, queue),
          child: _iconLabel(
            Icons.lightbulb_outline_rounded,
            hint.$1 == 2 ? copy.gridHintFill : copy.gridHint,
            MediaQuery.textScalerOf(context).scale(1) > 1.3,
          ),
        );
      },
    ),
  );

  void _next(BuildContext context, ValueChanged<String> queue) {
    final hint = _hintFor(run.puzzle);
    final target = _firstWrong(run);
    if (target == null) {
      hint.value = (0, null);
      return;
    }
    final (step, last) = hint.value;
    if (last != target || step == 0) {
      hint.value = (1, target);
    } else if (step == 1) {
      hint.value = (2, target);
    } else {
      hint.value = (0, null);
      // A revealed cell has its own sound, apart from right/wrong answers.
      FeedbackAudio.play(context, FeedbackCue.review);
      final p = run.puzzle;
      final want = List.generate(
        p.states,
        (v) => v,
      ).firstWhere((v) => p.accepts(target, v));
      if (run.input == GridInput.cycle) {
        final taps = (want - run.cells[target]) % p.states;
        for (var t = 0; t < taps; t++) {
          queue(GridPuzzleRun.cellAction(target));
        }
      } else {
        queue(GridPuzzleRun.cellAction(target));
        queue(GridPuzzleRun.valueAction(want));
      }
    }
  }
}
