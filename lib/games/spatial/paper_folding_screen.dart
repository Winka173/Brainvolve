import 'dart:math' as math;

import '../framework/candy_mark.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'paper_folding_rules.dart';
import 'paper_folding_session.dart';

class PaperFoldingScreen extends StatelessWidget {
  const PaperFoldingScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final PaperFoldingStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      PaperFoldingRun,
      PaperFoldingSession,
      PaperFoldingConflict
    >(
      initialSeed: initialSeed,
      title: copy.paperFoldingTitle,
      introduction: copy.paperFoldingIntro,
      resultTitle: copy.paperFoldingResult,
      resultSummary: (copy, run) =>
          copy.paperFoldingSummary(run.found, run.misses, run.extras),
      tierDescription: (index) {
        final tier = PaperFoldingTier.values[index];
        return copy.paperFoldingScope(
          tier.rounds,
          tier.size,
          tier.folds,
          tier.punches,
        );
      },
      practice: () => PaperFoldingRun(PaperFoldingDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activePaperFolding,
        latest: store.latestPaperFolding,
        start: (seed, tier) => store.startPaperFolding(
          seed: seed,
          tier: PaperFoldingTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.savePaperFolding(session, action, activeMs: elapsed),
        saveTime: store.savePaperFoldingTime,
        discard: store.discardPaperFolding,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  PaperFoldingRun run,
  ValueChanged<String>? act,
) {
  if (run.reviewing) return _panel(context, run, null);
  return [
    BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _panel(context, run, queue),
      ),
    ),
  ];
}

List<Widget> _panel(
  BuildContext context,
  PaperFoldingRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  VoidCallback? press(String action) =>
      act != null && run.canApply(action) ? () => act(action) : null;
  if (!run.answering) {
    final fold = run.punching ? null : puzzle.folds[run.step];
    final bounds = fold?.before ?? puzzle.folded;
    final punches = fold == null ? puzzle.punches : const <PaperCell>{};
    return [
      ChoiceHeading(
        fold == null
            ? copy.paperFoldingPunch
            : copy.paperFoldingStep(run.step + 1, puzzle.folds.length),
      ),
      const SizedBox(height: 6),
      if (fold != null)
        Text(_direction(copy, fold.direction))
      else
        Text(copy.paperFoldingPunchInstruction),
      const SizedBox(height: 8),
      AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.center,
          children: [
            for (final outgoing in previous) ExcludeSemantics(child: outgoing),
            ?current,
          ],
        ),
        child: _SheetDiagram(
          key: ValueKey(run.step),
          size: puzzle.size,
          bounds: bounds,
          crease: fold,
          punches: punches,
        ),
      ),
      const SizedBox(height: 9),
      TextButton(
        onPressed: press(PaperFoldingRun.previousFoldAction),
        child: Text(copy.paperFoldingPrevious),
      ),
      FilledButton(
        onPressed: press(PaperFoldingRun.foldAction),
        child: Text(
          fold == null ? copy.paperFoldingBeginMarking : copy.paperFoldingNext,
        ),
      ),
    ];
  }
  final found = run.marked.intersection(puzzle.solution).length;
  return [
    ChoiceHeading(
      run.reviewing ? copy.paperFoldingReview : copy.paperFoldingPrompt,
    ),
    const SizedBox(height: 5),
    Text(
      run.reviewing
          ? copy.paperFoldingBoardGrade(
              found,
              puzzle.solution.length,
              run.marked.length - found,
            )
          : copy.paperFoldingMarked(run.marked.length),
    ),
    const SizedBox(height: 8),
    _MarkGrid(run: run, press: press),
    const SizedBox(height: 8),
    if (run.reviewing) ...[
      for (final (index, fold) in puzzle.folds.indexed)
        Text(
          copy.paperFoldingRecap(index + 1, _direction(copy, fold.direction)),
        ),
      for (final (row, column) in puzzle.punches)
        Text(copy.paperFoldingPunchAt(row + 1, column + 1)),
    ] else ...[
      TextButton(
        onPressed: press(PaperFoldingRun.previousFoldAction),
        child: Text(copy.paperFoldingInspect),
      ),
      FilledButton(
        onPressed: press(PaperFoldingRun.checkAction),
        child: Text(copy.paperFoldingCheck),
      ),
    ],
  ];
}

String _direction(AppLocalizations copy, PaperFoldDirection direction) =>
    switch (direction) {
      PaperFoldDirection.left => copy.paperFoldingLeft,
      PaperFoldDirection.right => copy.paperFoldingRight,
      PaperFoldDirection.up => copy.paperFoldingUp,
      PaperFoldDirection.down => copy.paperFoldingDown,
    };

class _SheetDiagram extends StatelessWidget {
  const _SheetDiagram({
    super.key,
    required this.size,
    required this.bounds,
    required this.crease,
    required this.punches,
  });

  final int size;
  final SheetBounds bounds;
  final PaperFold? crease;
  final Set<PaperCell> punches;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final descriptions = [
      copy.paperFoldingBounds(
        bounds.top + 1,
        bounds.bottom,
        bounds.left + 1,
        bounds.right,
      ),
      for (final (row, column) in punches)
        copy.paperFoldingPunchAt(row + 1, column + 1),
    ];
    return Center(
      child: Semantics(
        container: true,
        label: descriptions.join(' '),
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: 216,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _SheetPainter(
                size,
                bounds,
                crease,
                punches,
                Theme.of(context).colorScheme,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetPainter extends CustomPainter {
  const _SheetPainter(
    this.gridSize,
    this.bounds,
    this.crease,
    this.punches,
    this.colors,
  );

  final int gridSize;
  final SheetBounds bounds;
  final PaperFold? crease;
  final Set<PaperCell> punches;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = (math.min(size.width, size.height) - 6) / gridSize;
    const inset = 3.0;
    final outline = Paint()
      ..color = colors.outlineVariant
      ..style = PaintingStyle.stroke;
    final ink = Paint();
    final landing = crease?.after;
    for (var row = 0; row < gridSize; row++) {
      for (var column = 0; column < gridSize; column++) {
        final cell = (row, column);
        final rect = Rect.fromLTWH(
          inset + column * unit,
          inset + row * unit,
          unit,
          unit,
        );
        ink.color = !bounds.contains(cell)
            ? colors.surfaceContainerLowest
            : landing != null && !landing.contains(cell)
            ? colors.tertiaryContainer
            : colors.primaryContainer;
        canvas.drawRect(rect, ink);
        canvas.drawRect(rect, outline);
        if (punches.contains(cell)) {
          ink.color = colors.onPrimaryContainer;
          canvas.drawCircle(rect.center, unit * .22, ink);
        }
      }
    }
    if (crease case final fold?) {
      final coordinate = inset + fold.crease * unit;
      final (begin, end) = fold.vertical
          ? (
              Offset(coordinate, inset + bounds.top * unit),
              Offset(coordinate, inset + bounds.bottom * unit),
            )
          : (
              Offset(inset + bounds.left * unit, coordinate),
              Offset(inset + bounds.right * unit, coordinate),
            );
      final line = Paint()
        ..color = colors.onSurface
        ..strokeWidth = 2;
      for (var dash = 0; dash < 16; dash++) {
        canvas.drawLine(
          Offset.lerp(begin, end, dash / 16)!,
          Offset.lerp(begin, end, (dash + .6) / 16)!,
          line,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SheetPainter oldDelegate) =>
      gridSize != oldDelegate.gridSize ||
      bounds != oldDelegate.bounds ||
      crease != oldDelegate.crease ||
      punches != oldDelegate.punches ||
      colors != oldDelegate.colors;
}

class _MarkGrid extends StatelessWidget {
  const _MarkGrid({required this.run, required this.press});
  final PaperFoldingRun run;
  final VoidCallback? Function(String) press;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    final marked = run.marked;
    final answers = run.reviewing ? puzzle.solution : const <PaperCell>{};
    return LayoutBuilder(
      builder: (context, constraints) {
        final minWidth = 47.0 * puzzle.size;
        final grid = SizedBox(
          width: math.max(minWidth, constraints.maxWidth),
          child: Table(
            children: [
              for (var row = 0; row < puzzle.size; row++)
                TableRow(
                  children: [
                    for (var column = 0; column < puzzle.size; column++)
                      _MarkCell(
                        copy: copy,
                        colors: colors,
                        row: row,
                        column: column,
                        marked: marked.contains((row, column)),
                        answer: answers.contains((row, column)),
                        review: run.reviewing,
                        onPressed: press(
                          PaperFoldingRun.markAction((
                            row,
                            column,
                          ), puzzle.size),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        );
        if (minWidth <= constraints.maxWidth) return grid;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(copy.paperFoldingScroll),
            const SizedBox(height: 5),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: grid,
            ),
          ],
        );
      },
    );
  }
}

class _MarkCell extends StatelessWidget {
  const _MarkCell({
    required this.copy,
    required this.colors,
    required this.row,
    required this.column,
    required this.marked,
    required this.answer,
    required this.review,
    required this.onPressed,
  });
  final AppLocalizations copy;
  final ColorScheme colors;
  final int row;
  final int column;
  final bool marked;
  final bool answer;
  final bool review;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final (caption, icon, background, foreground) = switch ((
      review,
      marked,
      answer,
    )) {
      (false, true, _) => (
        copy.paperFoldingSelected,
        Icons.circle,
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      (true, true, true) => (
        copy.paperFoldingFound,
        CandyIcons.check,
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      (true, false, true) => (
        copy.paperFoldingMissed,
        Icons.circle_outlined,
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      (true, true, false) => (
        copy.paperFoldingExtra,
        CandyIcons.cross,
        colors.errorContainer,
        colors.onErrorContainer,
      ),
      _ => (
        copy.paperFoldingBlank,
        null,
        colors.surfaceContainerLowest,
        colors.onSurface,
      ),
    };
    return Padding(
      padding: const EdgeInsets.all(1.5),
      child: SizedBox(
        height: 47,
        child: OutlinedButton(
          autofocus: row == 0 && column == 0 && !review,
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: Size.zero,
            padding: const EdgeInsets.all(2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            backgroundColor: background,
            disabledBackgroundColor: background,
            foregroundColor: foreground,
            disabledForegroundColor: foreground,
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: Semantics(
            label: copy.paperFoldingCell(row + 1, column + 1, caption),
            excludeSemantics: true,
            child: icon == null
                ? const SizedBox.square(dimension: 20)
                : Icon(icon, size: 19),
          ),
        ),
      ),
    );
  }
}
