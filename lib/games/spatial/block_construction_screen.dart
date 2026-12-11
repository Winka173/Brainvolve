import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'block_construction_rules.dart';
import 'block_construction_session.dart';
import 'cube_structure_painter.dart';

class BlockConstructionScreen extends StatelessWidget {
  const BlockConstructionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final BlockConstructionStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      BlockConstructionRun,
      BlockConstructionSession,
      BlockConstructionConflict
    >(
      initialSeed: initialSeed,
      title: copy.blockConstructionTitle,
      introduction: copy.blockConstructionIntro,
      resultTitle: copy.blockConstructionResult,
      resultSummary: (copy, run) =>
          copy.blockConstructionSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = BlockConstructionTier.values[index];
        return copy.blockConstructionScope(tier.rounds, tier.side, tier.layers);
      },
      practice: () => BlockConstructionRun(BlockConstructionDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) =>
              _ConstructionBoard(run: run, submit: submit),
        ),
      ],
      actions: (
        active: store.activeBlockConstruction,
        latest: store.latestBlockConstruction,
        start: (seed, tier) => store.startBlockConstruction(
          seed: seed,
          tier: BlockConstructionTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveBlockConstruction(session, action, activeMs: elapsed),
        saveTime: store.saveBlockConstructionTime,
        discard: store.discardBlockConstruction,
      ),
    );
  }
}

class _ConstructionBoard extends StatelessWidget {
  const _ConstructionBoard({required this.run, required this.submit});

  final BlockConstructionRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    final built = run.built;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.blockConstructionPrompt
              : run.correct
              ? copy.blockConstructionMatched
              : copy.blockConstructionMismatch,
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _ModelPanel(
                model: puzzle.target,
                turn: run.turn,
                layers: puzzle.layers,
                title: copy.blockConstructionTarget,
                caption: copy.blockConstructionView(run.turn * 90),
                background: colors.surfaceContainerLow,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ModelPanel(
                model: built,
                turn: 0,
                layers: puzzle.layers,
                title: copy.blockConstructionBuild,
                caption: copy.blockConstructionCount(built.blocks),
                background: colors.surfaceContainerHighest,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(copy.blockConstructionOrientation),
        if (run.reviewing) ...[
          const SizedBox(height: 6),
          if (!run.correct)
            Builder(
              builder: (context) {
                final gap = puzzle.target.difference(built);
                return Text(
                  copy.blockConstructionReview(gap.missing, gap.extra),
                );
              },
            ),
        ] else ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: perform(BlockConstructionRun.turnAction),
              icon: const Icon(Icons.rotate_90_degrees_cw_outlined),
              label: Text(copy.blockConstructionTurn),
            ),
          ),
          const SizedBox(height: 4),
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
                          final action = BlockConstructionRun.layerAction(
                            layer,
                          );
                          if (run.canApply(action)) submit(action);
                        },
                ),
            ],
          ),
          const SizedBox(height: 8),
          _LayerGrid(run: run, perform: perform),
          if (run.exhausted) ...[
            const SizedBox(height: 6),
            Text(copy.blockConstructionLimit),
          ],
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              TextButton(
                onPressed: perform(BlockConstructionRun.undoAction),
                child: Text(copy.blockConstructionUndo),
              ),
              TextButton(
                onPressed: perform(BlockConstructionRun.clearAction),
                child: Text(copy.blockConstructionClear),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FilledButton(
            onPressed: perform(BlockConstructionRun.checkAction),
            child: Text(copy.blockConstructionCheck),
          ),
        ],
      ],
    );
  }
}

class _LayerGrid extends StatelessWidget {
  const _LayerGrid({required this.run, required this.perform});

  final BlockConstructionRun run;
  final VoidCallback? Function(String) perform;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final side = run.puzzle.side;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 64.0 * side),
        child: Column(
          children: [
            for (var row = 0; row < side; row++)
              Row(
                children: [
                  for (var column = 0; column < side; column++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Builder(
                          builder: (context) {
                            final index = row * side + column;
                            final state = run.cell(index);
                            final label = switch (state) {
                              BlockCellState.placed =>
                                copy.blockConstructionPlaced,
                              BlockCellState.covered =>
                                copy.blockConstructionCovered,
                              BlockCellState.open => copy.blockConstructionOpen,
                              BlockCellState.unsupported =>
                                copy.blockConstructionUnsupported,
                            };
                            final filled =
                                state == BlockCellState.placed ||
                                state == BlockCellState.covered;
                            return AspectRatio(
                              aspectRatio: 1,
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(44, 44),
                                  backgroundColor: switch (state) {
                                    BlockCellState.placed =>
                                      colors.primaryContainer,
                                    BlockCellState.covered =>
                                      colors.secondaryContainer,
                                    _ => null,
                                  },
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                onPressed: perform(
                                  BlockConstructionRun.cellAction(index),
                                ),
                                child: Semantics(
                                  excludeSemantics: true,
                                  label: copy.blockConstructionCell(
                                    row + 1,
                                    column + 1,
                                    label,
                                  ),
                                  child: Icon(
                                    switch (state) {
                                      BlockCellState.placed =>
                                        Icons.check_box_outlined,
                                      BlockCellState.covered =>
                                        Icons.layers_outlined,
                                      BlockCellState.open => Icons.add,
                                      BlockCellState.unsupported =>
                                        Icons.block_outlined,
                                    },
                                    size: 20,
                                    color: filled
                                        ? colors.onPrimaryContainer
                                        : null,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ModelPanel extends StatelessWidget {
  const _ModelPanel({
    required this.model,
    required this.turn,
    required this.layers,
    required this.title,
    required this.caption,
    required this.background,
  });

  final BlockModel model;
  final int turn;
  final int layers;
  final String title;
  final String caption;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final rows = [
      for (var row = 0; row < model.side; row++)
        model.heights
            .sublist(row * model.side, (row + 1) * model.side)
            .join(' '),
    ].join(' · ');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Semantics(
          image: true,
          label: copy.blockConstructionModel(title, caption, rows),
          excludeSemantics: true,
          child: Column(
            children: [
              Text(title, textAlign: TextAlign.center),
              LayoutBuilder(
                builder: (context, limits) => SizedBox(
                  height: limits.maxWidth >= 180 ? 168 : 136,
                  width: double.infinity,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: CubeStructurePainter.heights(
                        model.side,
                        model.heights,
                        turn,
                        colors,
                        showOrientation: true,
                        scale: layers,
                      ),
                    ),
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
