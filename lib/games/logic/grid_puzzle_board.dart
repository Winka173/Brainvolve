import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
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
    const SizedBox(height: 12),
    _GridView<P>(run: run, look: look, send: input == null ? null : send),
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
            icon: const Icon(Icons.check_rounded),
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
        final cell = ((constraints.maxWidth - leftW - rightW) / p.cols).clamp(
          18.0,
          look.maxCell,
        );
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
                      left: leftW + (i % p.cols) * cell,
                      top: topH + (i ~/ p.cols) * cell,
                      width: cell,
                      height: cell,
                      child: _Cell(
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
    required this.label,
    required this.given,
    required this.selected,
    required this.right,
    required this.onTap,
    required this.scheme,
    required this.child,
  });

  final String label;
  final bool given;
  final bool selected;
  final bool? right;
  final VoidCallback? onTap;
  final ColorScheme scheme;
  final Widget child;

  @override
  Widget build(BuildContext context) {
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
