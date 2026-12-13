import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import 'fractal_pattern_rules.dart';
import 'fractal_pattern_session.dart';

class FractalPatternScreen extends StatelessWidget {
  const FractalPatternScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final FractalPatternStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      FractalPatternRun,
      FractalPatternSession,
      FractalPatternConflict
    >(
      initialSeed: initialSeed,
      title: copy.fractalPatternTitle,
      introduction: copy.fractalPatternIntro,
      resultTitle: copy.fractalPatternResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = FractalPatternTier.values[index];
        return copy.fractalPatternScope(tier.rounds, tier.scale, tier.ask);
      },
      practice: () => FractalPatternRun(FractalPatternDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _FractalBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeFractalPattern,
        latest: store.latestFractalPattern,
        start: (seed, tier) => store.startFractalPattern(
          seed: seed,
          tier: FractalPatternTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveFractalPattern(session, action, activeMs: elapsed),
        saveTime: store.saveFractalPatternTime,
        discard: store.discardFractalPattern,
      ),
    );
  }
}

/// Rows of filled (1) and empty (0) cells, for screen readers.
String gridRows(FractalGrid grid) => [
  for (var r = 0; r < grid.size; r++)
    [for (var c = 0; c < grid.size; c++) grid.at(r, c) ? '1' : '0'].join(),
].join(' · ');

class _FractalBoard extends StatelessWidget {
  const _FractalBoard(this.run, this.submit);

  final FractalPatternRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    final rule = [
      copy.fractalPatternFilledRule(gridRows(puzzle.filled)),
      copy.fractalPatternEmptyRule(gridRows(puzzle.empty)),
    ].join(' ');
    final steps = [
      for (final (index, grid) in puzzle.shown.indexed)
        copy.fractalPatternStep(index + 1, gridRows(grid)),
    ].join(' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.fractalPatternPrompt(puzzle.ask)
              : run.correct
              ? copy.colorPatternCorrect
              : copy.colorPatternIncorrect,
        ),
        const SizedBox(height: 8),
        Semantics(
          container: true,
          label: '$rule $steps',
          excludeSemantics: true,
          child: Wrap(
            spacing: 16,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              _Labelled(
                copy.fractalPatternFilledTitle,
                FractalView(puzzle.filled, 44, colors),
              ),
              _Labelled(
                copy.fractalPatternEmptyTitle,
                FractalView(puzzle.empty, 44, colors),
              ),
              for (final (index, grid) in puzzle.shown.indexed)
                _Labelled(
                  copy.fractalPatternStepTitle(index + 1),
                  FractalView(grid, 44.0 + 22 * index, colors),
                ),
            ],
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
                for (final (index, grid) in puzzle.choices.indexed)
                  ChoiceMark(
                    reviewing: run.reviewing,
                    answer: index == puzzle.answerIndex,
                    chosen: index == run.selected,
                    child: SizedBox(
                      width: width,
                      child: _Choice(
                        run: run,
                        index: index,
                        grid: grid,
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

class _Labelled extends StatelessWidget {
  const _Labelled(this.label, this.child);

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [Text(label), const SizedBox(height: 4), child],
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.run,
    required this.index,
    required this.grid,
    required this.submit,
  });

  final FractalPatternRun run;
  final int index;
  final FractalGrid grid;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final action = FractalPatternRun.answerAction(index);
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
        label: copy.fractalPatternChoice(title, gridRows(grid)),
        child: Column(
          children: [
            Text(title),
            const SizedBox(height: 4),
            FractalView(grid, 112, colors),
          ],
        ),
      ),
    );
  }
}

class FractalView extends StatelessWidget {
  const FractalView(this.grid, this.dimension, this.colors, {super.key});

  final FractalGrid grid;
  final double dimension;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: dimension,
    child: CustomPaint(painter: _FractalPainter(grid, colors)),
  );
}

class _FractalPainter extends CustomPainter {
  _FractalPainter(this.grid, this.colors);

  final FractalGrid grid;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / grid.size;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = colors.surfaceContainerLow,
    );
    final fill = Paint()..color = colors.primary;
    for (var r = 0; r < grid.size; r++) {
      for (var c = 0; c < grid.size; c++) {
        if (grid.at(r, c)) {
          canvas.drawRect(Rect.fromLTWH(c * unit, r * unit, unit, unit), fill);
        }
      }
    }
    final line = Paint()
      ..color = colors.outlineVariant
      ..strokeWidth = 0.6;
    for (var i = 1; i < grid.size; i++) {
      canvas.drawLine(Offset(i * unit, 0), Offset(i * unit, size.height), line);
      canvas.drawLine(Offset(0, i * unit), Offset(size.width, i * unit), line);
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = colors.outline
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_FractalPainter oldDelegate) =>
      oldDelegate.grid.key != grid.key || oldDelegate.colors != colors;
}
