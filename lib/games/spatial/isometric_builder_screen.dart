import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'block_layer_grid.dart';
import 'cube_structure_painter.dart';
import 'isometric_builder_rules.dart';
import 'isometric_builder_session.dart';

class IsometricBuilderScreen extends StatelessWidget {
  const IsometricBuilderScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final IsometricBuilderStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      IsometricBuilderRun,
      IsometricBuilderSession,
      IsometricBuilderConflict
    >(
      initialSeed: initialSeed,
      title: copy.isometricBuilderTitle,
      introduction: copy.isometricBuilderIntro,
      resultTitle: copy.isometricBuilderResult,
      resultSummary: (copy, run) =>
          copy.isometricBuilderSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = IsometricBuilderTier.values[index];
        return copy.isometricBuilderScope(tier.rounds, tier.side, tier.layers);
      },
      practice: () => IsometricBuilderRun(IsometricBuilderDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _BuilderBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeIsometricBuilder,
        latest: store.latestIsometricBuilder,
        start: (seed, tier) => store.startIsometricBuilder(
          seed: seed,
          tier: IsometricBuilderTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveIsometricBuilder(session, action, activeMs: elapsed),
        saveTime: store.saveIsometricBuilderTime,
        discard: store.discardIsometricBuilder,
      ),
    );
  }
}

class _BuilderBoard extends StatelessWidget {
  const _BuilderBoard(this.run, this.submit);

  final IsometricBuilderRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    final views = puzzle.views;
    final side = puzzle.side;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    final top = [
      for (var row = 0; row < side; row++)
        [
          for (var column = 0; column < side; column++)
            views.top[row * side + column] ? '1' : '0',
        ].join(' '),
    ].join(' · ');
    final right = views.right.reversed.toList();
    final blocks = run.built.fold(0, (sum, height) => sum + height);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.isometricBuilderPrompt
              : run.correct
              ? copy.isometricBuilderMatched
              : copy.isometricBuilderMismatch,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _View(
              title: copy.isometricBuilderTopView,
              label: copy.isometricBuilderTopLabel(top),
              painter: _TopPainter(side, views.top, colors),
            ),
            _View(
              title: copy.isometricBuilderFrontView,
              label: copy.isometricBuilderFrontLabel(views.front.join(' ')),
              painter: _ProfilePainter(views.front, puzzle.layers, colors),
            ),
            _View(
              title: copy.isometricBuilderRightView,
              label: copy.isometricBuilderRightLabel(right.join(' ')),
              painter: _ProfilePainter(right, puzzle.layers, colors),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(copy.isometricBuilderOrientation),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Model(
                title: copy.isometricBuilderBuild,
                caption: copy.blockConstructionCount(blocks),
                side: side,
                heights: run.built,
                layers: puzzle.layers,
              ),
            ),
            if (run.reviewing) ...[
              const SizedBox(width: 8),
              Expanded(
                child: _Model(
                  title: copy.isometricBuilderTarget,
                  caption: copy.blockConstructionCount(
                    puzzle.target.fold(0, (sum, height) => sum + height),
                  ),
                  side: side,
                  heights: puzzle.target,
                  layers: puzzle.layers,
                ),
              ),
            ],
          ],
        ),
        if (run.reviewing && !run.correct) ...[
          const SizedBox(height: 6),
          Text(
            copy.isometricBuilderDiffer(
              [
                if (run.mismatched.top) copy.isometricBuilderTopView,
                if (run.mismatched.front) copy.isometricBuilderFrontView,
                if (run.mismatched.right) copy.isometricBuilderRightView,
              ].join(', '),
            ),
          ),
        ],
        if (!run.reviewing) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (var layer = 1; layer <= puzzle.layers; layer++)
                ChoiceChip(
                  label: Text(copy.blockConstructionLayer(layer)),
                  selected: run.layer == layer,
                  onSelected: run.layer == layer
                      ? null
                      : (_) {
                          final action = IsometricBuilderRun.layerAction(layer);
                          if (run.canApply(action)) submit(action);
                        },
                ),
            ],
          ),
          const SizedBox(height: 8),
          BlockLayerGrid(side: side, cell: run.cell, perform: perform),
          if (run.exhausted) ...[
            const SizedBox(height: 6),
            Text(copy.blockConstructionLimit),
          ],
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              TextButton(
                onPressed: perform(IsometricBuilderRun.undoAction),
                child: Text(copy.blockConstructionUndo),
              ),
              TextButton(
                onPressed: perform(IsometricBuilderRun.clearAction),
                child: Text(copy.blockConstructionClear),
              ),
            ],
          ),
          FilledButton(
            onPressed: perform(IsometricBuilderRun.checkAction),
            child: Text(copy.isometricBuilderCheck),
          ),
        ],
      ],
    );
  }
}

class _View extends StatelessWidget {
  const _View({
    required this.title,
    required this.label,
    required this.painter,
  });

  final String title;
  final String label;
  final CustomPainter painter;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    image: true,
    label: label,
    excludeSemantics: true,
    child: SizedBox(
      width: 96,
      child: Column(
        children: [
          Text(title, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          SizedBox.square(dimension: 88, child: CustomPaint(painter: painter)),
        ],
      ),
    ),
  );
}

class _TopPainter extends CustomPainter {
  _TopPainter(this.side, this.cells, this.colors);

  final int side;
  final List<bool> cells;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / side;
    for (var index = 0; index < cells.length; index++) {
      final rect = Rect.fromLTWH(
        index % side * unit,
        index ~/ side * unit,
        unit,
        unit,
      ).deflate(1);
      canvas.drawRect(
        rect,
        Paint()
          ..color = cells[index] ? colors.primary : colors.surfaceContainerLow,
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = colors.outline
          ..style = PaintingStyle.stroke,
      );
    }
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()
        ..color = colors.primary
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_TopPainter oldDelegate) =>
      oldDelegate.cells.join() != cells.join() || oldDelegate.colors != colors;
}

class _ProfilePainter extends CustomPainter {
  _ProfilePainter(this.heights, this.layers, this.colors);

  final List<int> heights;
  final int layers;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final unit =
        size.width / (heights.length > layers ? heights.length : layers);
    final left = (size.width - unit * heights.length) / 2;
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()
        ..color = colors.outline
        ..strokeWidth = 2,
    );
    for (final (index, height) in heights.indexed) {
      for (var level = 0; level < height; level++) {
        final rect = Rect.fromLTWH(
          left + index * unit,
          size.height - (level + 1) * unit,
          unit,
          unit,
        ).deflate(1);
        canvas.drawRect(rect, Paint()..color = colors.tertiaryContainer);
        canvas.drawRect(
          rect,
          Paint()
            ..color = colors.outline
            ..style = PaintingStyle.stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ProfilePainter oldDelegate) =>
      oldDelegate.heights.join() != heights.join() ||
      oldDelegate.colors != colors;
}

class _Model extends StatelessWidget {
  const _Model({
    required this.title,
    required this.caption,
    required this.side,
    required this.heights,
    required this.layers,
  });

  final String title;
  final String caption;
  final int side;
  final List<int> heights;
  final int layers;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final rows = [
      for (var row = 0; row < side; row++)
        heights.sublist(row * side, (row + 1) * side).join(' '),
    ].join(' · ');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Semantics(
          container: true,
          image: true,
          label: copy.blockConstructionModel(title, caption, rows),
          excludeSemantics: true,
          child: Column(
            children: [
              Text(title, textAlign: TextAlign.center),
              SizedBox(
                height: 132,
                width: double.infinity,
                child: CustomPaint(
                  painter: CubeStructurePainter.heights(
                    side,
                    heights,
                    0,
                    colors,
                    showOrientation: true,
                    scale: layers,
                  ),
                ),
              ),
              Text(caption, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
