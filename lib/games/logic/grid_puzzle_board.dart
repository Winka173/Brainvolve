import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../core/audio/feedback_audio.dart';
import '../../core/audio/feedback_cue.dart';
import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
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
    this.maxCell = 56,
    this.conflict,
  });

  /// Draws a cell's content.
  final Widget Function(BuildContext context, P puzzle, int cell, int value)
  cell;

  /// What a screen reader hears for a cell.
  final String Function(AppLocalizations copy, P puzzle, int cell, int value)
  cellLabel;

  /// Clue text beside each column (top, bottom) or row (left, right).
  final List<String> Function(P puzzle)? top;
  final List<String> Function(P puzzle)? bottom;
  final List<String> Function(P puzzle)? left;
  final List<String> Function(P puzzle)? right;

  /// Painted over the grid (cell size given), e.g. signs or cage borders.
  final CustomPainter Function(P puzzle, double cellSize)? overlay;

  /// Labels for the value keys of pad input (value 0 clears).
  final String Function(int value)? valueLabel;

  /// Whether row (`row: true`) or column [index] already meets its clue;
  /// its clue then fades with a tick.
  final bool Function(
    P puzzle,
    List<int> cells,
    int index, {
    required bool row,
  })?
  lineDone;

  final double maxCell;

  /// A plain reason the current grid breaks a rule (shown under the
  /// heading), or null.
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

/// The shared board: heading, grid with clues, value keys for pad input,
/// and Undo, Restart and Check.
List<Widget> gridPuzzleBoard<P extends GridPuzzle>(
  BuildContext context,
  GridPuzzleRun<P> run,
  ValueChanged<String>? act,
  GridLook<P> look, {
  required String prompt,
}) {
  final copy = AppLocalizations.of(context);
  final input = run.reviewing ? null : act;
  void send(String a) {
    if (input != null && run.canApply(a)) input(a);
  }

  return [
    Semantics(
      liveRegion: true,
      child: ChoiceHeading(
        run.reviewing
            ? (run.correct ? copy.gridSolved : copy.gridChecked)
            : prompt,
      ),
    ),
    if (!run.reviewing)
      Builder(
        builder: (context) {
          final reason = look.conflict?.call(copy, run.puzzle, run.cells);
          return reason == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      reason,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                );
        },
      ),
    const SizedBox(height: 12),
    // Shaking the phone undoes the last edit, like the Undo button.
    ShakeToUndo(
      onShake: input == null ? null : () => send(GridPuzzleRun.undoAction),
      child: _GridView<P>(
        run: run,
        look: look,
        send: input == null ? null : send,
      ),
    ),
    if (!run.reviewing) ...[
      const SizedBox(height: 8),
      _HintBar(run: run, send: input == null ? null : send),
    ],
    if (!run.reviewing) ...[
      if (run.input == GridInput.pad) ...[
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var v = 1; v < run.puzzle.states; v++)
              SizedBox(
                width: 52,
                height: 48,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: run.canApply(GridPuzzleRun.valueAction(v))
                      ? () => send(GridPuzzleRun.valueAction(v))
                      : null,
                  child: Text(look.valueLabel?.call(v) ?? '$v'),
                ),
              ),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: run.canApply(GridPuzzleRun.valueAction(0))
                    ? () => send(GridPuzzleRun.valueAction(0))
                    : null,
                child: Text(copy.gridErase),
              ),
            ),
          ],
        ),
      ],
      const SizedBox(height: 12),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: run.canApply(GridPuzzleRun.undoAction)
                ? () => send(GridPuzzleRun.undoAction)
                : null,
            icon: const Icon(Icons.undo_rounded),
            label: Text(copy.gridUndo),
          ),
          OutlinedButton.icon(
            onPressed: run.canApply(GridPuzzleRun.restartAction)
                ? () => send(GridPuzzleRun.restartAction)
                : null,
            icon: const Icon(Icons.restart_alt_rounded),
            label: Text(copy.gridRestart),
          ),
          FilledButton.icon(
            onPressed: run.canApply(GridPuzzleRun.checkAction)
                ? () => send(GridPuzzleRun.checkAction)
                : null,
            icon: const Icon(CandyIcons.check),
            label: Text(copy.gridCheck),
          ),
        ],
      ),
    ],
  ];
}

class _GridView<P extends GridPuzzle> extends StatelessWidget {
  const _GridView({required this.run, required this.look, required this.send});

  final GridPuzzleRun<P> run;
  final GridLook<P> look;
  final ValueChanged<String>? send;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final p = run.puzzle;
    final top = look.top?.call(p);
    final bottom = look.bottom?.call(p);
    final left = look.left?.call(p);
    final right = look.right?.call(p);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    double clueExtent(List<String>? clues, {required bool horizontal}) {
      if (clues == null) return 0;
      final longest = clues.fold(0, (m, c) => c.length > m ? c.length : m);
      return horizontal
          ? (10.0 + 9 * longest) * textScale.clamp(1, 1.6)
          : (14.0 +
                    14 *
                        ('\n'.allMatches(clues.join('\n')).length /
                                clues.length +
                            1)) *
                textScale.clamp(1, 1.6);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final leftW = clueExtent(left, horizontal: true);
        final rightW = clueExtent(right, horizontal: true);
        final topH = top == null
            ? 0.0
            : (6.0 +
                      16 *
                          top.fold(
                            1,
                            (m, c) => '\n'.allMatches(c).length + 1 > m
                                ? '\n'.allMatches(c).length + 1
                                : m,
                          )) *
                  textScale.clamp(1, 1.6);
        final bottomH = bottom == null ? 0.0 : 22.0 * textScale.clamp(1, 1.6);
        // Fit the grid in roughly half the screen height too, so the
        // board and its buttons need no scrolling on most phones.
        final byHeight =
            (MediaQuery.sizeOf(context).height * .5 - topH - bottomH) / p.rows;
        final cell = [
          (constraints.maxWidth - leftW - rightW) / p.cols,
          byHeight,
          look.maxCell,
        ].reduce((a, b) => a < b ? a : b).clamp(18.0, look.maxCell);
        final w = cell * p.cols, h = cell * p.rows;
        bool done(int i, {required bool row}) =>
            look.lineDone?.call(p, run.cells, i, row: row) ?? false;
        Widget clue(String text, bool finished) => AnimatedOpacity(
          opacity: finished ? .35 : 1,
          duration: Motion.of(context, MotionToken.fastEffects),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700, height: 1.1),
          ),
        );
        return Center(
          child: Semantics(
            container: true,
            label: copy.gridBoard(p.rows, p.cols),
            child: SizedBox(
              width: leftW + w + rightW,
              height: topH + h + bottomH,
              child: Stack(
                children: [
                  if (top != null)
                    for (var c = 0; c < p.cols; c++)
                      Positioned(
                        left: leftW + c * cell,
                        top: 0,
                        width: cell,
                        height: topH,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: clue(top[c], done(c, row: false)),
                        ),
                      ),
                  if (bottom != null)
                    for (var c = 0; c < p.cols; c++)
                      Positioned(
                        left: leftW + c * cell,
                        top: topH + h,
                        width: cell,
                        height: bottomH,
                        child: Center(child: clue(bottom[c], false)),
                      ),
                  if (left != null)
                    for (var r = 0; r < p.rows; r++)
                      Positioned(
                        left: 0,
                        top: topH + r * cell,
                        width: leftW - 4,
                        height: cell,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: clue(left[r], done(r, row: true)),
                        ),
                      ),
                  if (right != null)
                    for (var r = 0; r < p.rows; r++)
                      Positioned(
                        left: leftW + w + 4,
                        top: topH + r * cell,
                        width: rightW - 4,
                        height: cell,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: clue(right[r], false),
                        ),
                      ),
                  for (var i = 0; i < p.rows * p.cols; i++)
                    Positioned(
                      key: ValueKey('cell-${identityHashCode(p)}-$i'),
                      left: leftW + (i % p.cols) * cell,
                      top: topH + (i ~/ p.cols) * cell,
                      width: cell,
                      height: cell,
                      child: _Cell(
                        order: i ~/ p.cols + i % p.cols,
                        hint: _hintFor(p),
                        row: i ~/ p.cols,
                        cols: p.cols,
                        index: i,
                        label: look.cellLabel(copy, p, i, run.cells[i]),
                        given: run.isGiven(i),
                        selected: run.selected == i,
                        right: run.reviewing && !run.isGiven(i)
                            ? run.cellRight(i)
                            : null,
                        onTap: send == null || run.isGiven(i)
                            ? null
                            : () => send!(GridPuzzleRun.cellAction(i)),
                        scheme: scheme,
                        child: look.cell(context, p, i, run.cells[i]),
                      ),
                    ),
                  if (look.overlay != null)
                    Positioned(
                      left: leftW,
                      top: topH,
                      width: w,
                      height: h,
                      child: IgnorePointer(
                        child: CustomPaint(painter: look.overlay!(p, cell)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.order,
    required this.hint,
    required this.row,
    required this.cols,
    required this.index,
    required this.label,
    required this.given,
    required this.selected,
    required this.right,
    required this.onTap,
    required this.scheme,
    required this.child,
  });

  /// Diagonal position, for the staggered entrance.
  final int order;
  final ValueNotifier<(int, int?)> hint;
  final int row;
  final int cols;
  final int index;
  final String label;
  final bool given;
  final bool selected;
  final bool? right;
  final VoidCallback? onTap;
  final ColorScheme scheme;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cell = ValueListenableBuilder<(int, int?)>(
      valueListenable: hint,
      builder: (context, h, child) {
        final (step, target) = h;
        final lit =
            target != null &&
            ((step == 1 && target ~/ cols == row) ||
                (step == 2 && target == index));
        return DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: lit
                ? Border.all(color: const Color(0xfff59e0b), width: 3)
                : null,
          ),
          child: child,
        );
      },
      child: _face(context),
    );
    if (Motion.still(context)) return cell;
    // The board deals itself in, corner first.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 220 + 25 * order),
      builder: (context, t, child) {
        final local = ((t * (220 + 25 * order) - 25 * order) / 220).clamp(
          0.0,
          1.0,
        );
        return Opacity(
          opacity: local,
          child: Transform.scale(scale: .7 + .3 * local, child: child),
        );
      },
      child: cell,
    );
  }

  Widget _face(BuildContext context) {
    return Semantics(
      button: !given,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: right == null
                ? (selected
                      ? scheme.primaryContainer
                      : given
                      ? scheme.surfaceContainerHighest
                      : scheme.surfaceContainerLow)
                : right!
                ? const Color(0xffdcfce7)
                : scheme.errorContainer,
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(4),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Hints in three steps: which row to look at, which cell, then the answer
/// for that cell (entered through the normal actions).
class _HintBar extends StatelessWidget {
  const _HintBar({required this.run, required this.send});

  final GridPuzzleRun run;
  final ValueChanged<String>? send;

  void _next(BuildContext context) {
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
          send?.call(GridPuzzleRun.cellAction(target));
        }
      } else {
        send?.call(GridPuzzleRun.cellAction(target));
        send?.call(GridPuzzleRun.valueAction(want));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ValueListenableBuilder<(int, int?)>(
      valueListenable: _hintFor(run.puzzle),
      builder: (context, h, _) {
        final (step, target) = h;
        final cols = run.puzzle.cols;
        return Column(
          children: [
            if (target != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  step == 1
                      ? copy.gridHintRow(target ~/ cols + 1)
                      : copy.gridHintCell(
                          target ~/ cols + 1,
                          target % cols + 1,
                        ),
                  textAlign: TextAlign.center,
                ),
              ),
            TextButton.icon(
              onPressed: send == null ? null : () => _next(context),
              icon: const Icon(Icons.lightbulb_outline_rounded),
              label: Text(step == 2 ? copy.gridHintFill : copy.gridHint),
            ),
          ],
        );
      },
    );
  }
}
