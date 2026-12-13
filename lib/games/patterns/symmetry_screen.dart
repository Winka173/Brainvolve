import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import 'symmetry_rules.dart';
import 'symmetry_session.dart';

class SymmetryScreen extends StatelessWidget {
  const SymmetryScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SymmetryStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<SymmetryRun, SymmetrySession, SymmetryConflict>(
      initialSeed: initialSeed,
      title: copy.symmetryTitle,
      introduction: copy.symmetryIntro,
      resultTitle: copy.symmetryResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = SymmetryTier.values[index];
        return copy.symmetryScope(tier.rounds, tier.size, tier.axes.length);
      },
      practice: () => SymmetryRun(SymmetryDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _SymmetryBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeSymmetry,
        latest: store.latestSymmetry,
        start: (seed, tier) =>
            store.startSymmetry(seed: seed, tier: SymmetryTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveSymmetry(session, action, activeMs: elapsed),
        saveTime: store.saveSymmetryTime,
        discard: store.discardSymmetry,
      ),
    );
  }
}

String axisName(AppLocalizations copy, MirrorAxis axis) => switch (axis) {
  MirrorAxis.vertical => copy.symmetryVertical,
  MirrorAxis.horizontal => copy.symmetryHorizontal,
  MirrorAxis.diagonal => copy.symmetryDiagonal,
};

/// Filled cells as row and column numbers, for screen readers.
String cellList(Set<Cell> cells) =>
    (cells.toList()..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2))
        .map((c) => '${c.$1 + 1}-${c.$2 + 1}')
        .join(' ');

class _SymmetryBoard extends StatelessWidget {
  const _SymmetryBoard(this.run, this.submit);

  final SymmetryRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.symmetryPrompt(axisName(copy, puzzle.axis))
              : run.correct
              ? copy.symmetryCorrect
              : copy.symmetryIncorrect,
        ),
        const SizedBox(height: 8),
        Center(
          child: Semantics(
            container: true,
            label: copy.symmetryGiven(
              axisName(copy, puzzle.axis),
              cellList(puzzle.shown),
            ),
            excludeSemantics: true,
            child: _Grid(
              puzzle: puzzle,
              filled: run.reviewing
                  ? {...puzzle.shown, ...puzzle.answer}
                  : puzzle.shown,
              dimension: 180,
              colors: colors,
              showMissing: true,
            ),
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, limits) {
            final columns = limits.maxWidth >= 520 ? puzzle.optionCount : 2;
            final width = (limits.maxWidth - 8 * (columns - 1)) / columns;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (index, choice) in puzzle.choices.indexed)
                  ChoiceMark(
                    reviewing: run.reviewing,
                    answer: index == puzzle.answerIndex,
                    chosen: index == run.selected,
                    child: SizedBox(
                      width: width,
                      child: _Choice(
                        run: run,
                        index: index,
                        choice: choice,
                        submit: submit,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (run.reviewing) ...[
          const SizedBox(height: 8),
          Text(copy.shapeTransformationAnswer(puzzle.answerIndex + 1)),
        ],
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.run,
    required this.index,
    required this.choice,
    required this.submit,
  });

  final SymmetryRun run;
  final int index;
  final Set<Cell> choice;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final action = SymmetryRun.answerAction(index);
    final isAnswer = run.reviewing && index == run.puzzle.answerIndex;
    final isWrong = run.reviewing && index == run.selected && !isAnswer;
    final title = copy.shapeTransformationOption(index + 1);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: isAnswer
            ? colors.primaryContainer
            : isWrong
            ? colors.errorContainer
            : null,
      ),
      onPressed: run.canApply(action) ? () => submit(action) : null,
      child: Semantics(
        excludeSemantics: true,
        label: copy.symmetryChoice(title, cellList(choice)),
        child: Column(
          children: [
            Text(title),
            const SizedBox(height: 4),
            _Grid(
              puzzle: run.puzzle,
              filled: {...run.puzzle.shown, ...choice},
              dimension: 96,
              colors: colors,
              showMissing: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.puzzle,
    required this.filled,
    required this.dimension,
    required this.colors,
    required this.showMissing,
  });

  final SymmetryPuzzle puzzle;
  final Set<Cell> filled;
  final double dimension;
  final ColorScheme colors;
  final bool showMissing;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: dimension,
    child: CustomPaint(
      painter: _GridPainter(puzzle, filled, colors, showMissing),
    ),
  );
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.puzzle, this.filled, this.colors, this.showMissing);

  final SymmetryPuzzle puzzle;
  final Set<Cell> filled;
  final ColorScheme colors;
  final bool showMissing;

  @override
  void paint(Canvas canvas, Size size) {
    final n = puzzle.size;
    final unit = size.width / n;
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final rect = Rect.fromLTWH(c * unit, r * unit, unit, unit).deflate(1);
        final isGiven = given(puzzle.axis, (r, c), n);
        canvas.drawRect(
          rect,
          Paint()
            ..color = filled.contains((r, c))
                ? (isGiven ? colors.primary : colors.secondary)
                : (showMissing && !isGiven
                      ? colors.surfaceContainerHighest
                      : colors.surfaceContainerLow),
        );
        canvas.drawRect(
          rect,
          Paint()
            ..color = colors.outlineVariant
            ..style = PaintingStyle.stroke,
        );
      }
    }
    final axis = Paint()
      ..color = colors.tertiary
      ..strokeWidth = 3;
    switch (puzzle.axis) {
      case MirrorAxis.vertical:
        canvas.drawLine(
          Offset(size.width / 2, 0),
          Offset(size.width / 2, size.height),
          axis,
        );
      case MirrorAxis.horizontal:
        canvas.drawLine(
          Offset(0, size.height / 2),
          Offset(size.width, size.height / 2),
          axis,
        );
      case MirrorAxis.diagonal:
        canvas.drawLine(Offset.zero, Offset(size.width, size.height), axis);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) =>
      oldDelegate.puzzle != puzzle ||
      oldDelegate.filled.length != filled.length ||
      oldDelegate.colors != colors;
}
