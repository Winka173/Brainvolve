import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_exposure.dart';
import 'memory_matrix_grid.dart';
import 'memory_matrix_rules.dart';
import 'memory_matrix_session.dart';

class MemoryMatrixScreen extends StatelessWidget {
  const MemoryMatrixScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MemoryMatrixStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MemoryMatrixRun,
      MemoryMatrixSession,
      MemoryMatrixConflict
    >(
      initialSeed: initialSeed,
      title: copy.memoryMatrixTitle,
      introduction: copy.memoryMatrixIntro,
      resultTitle: copy.memoryMatrixResult,
      resultSummary: (copy, run) =>
          copy.memoryMatrixCount(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = MemoryMatrixTier.values[index];
        return copy.memoryMatrixScope(
          tier.rounds,
          tier.side,
          tier.tiles,
          tier.exposureMs ~/ 1000,
        );
      },
      practice: () => MemoryMatrixRun(const MemoryMatrixDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeMemoryMatrix,
        latest: store.latestMemoryMatrix,
        start: (seed, tier) => store.startMemoryMatrix(
          seed: seed,
          tier: MemoryMatrixTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMemoryMatrix(session, action, activeMs: elapsed),
        saveTime: store.saveMemoryMatrixTime,
        discard: store.discardMemoryMatrix,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  MemoryMatrixRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final board = run.board;
  final original = MemoryMatrixGrid(
    side: board.side,
    marked: board.tiles.keys.toSet(),
    shapes: {
      for (final item in board.tiles.entries) item.key: item.value.shape,
    },
    textures: {
      for (final item in board.tiles.entries) item.key: item.value.texture,
    },
  );
  return switch (run.phase) {
    MemoryMatrixPhase.study => [
      TimedExposure(
        key: ValueKey(run.round),
        duration: run.deck.exposure,
        hide: act == null ? null : () => act(MemoryMatrixRun.hideAction),
        visible: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChoiceHeading(copy.memoryMatrixStudy),
            const SizedBox(height: 8),
            Text(copy.memoryMatrixStudyHelp),
            const SizedBox(height: 12),
            original,
          ],
        ),
        concealed: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChoiceHeading(copy.memoryMatrixHidden),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: act == null
                  ? null
                  : () => act(MemoryMatrixRun.hideAction),
              child: Text(copy.memoryMatrixContinue),
            ),
          ],
        ),
      ),
    ],
    MemoryMatrixPhase.positions ||
    MemoryMatrixPhase.shapes ||
    MemoryMatrixPhase.textures => [
      _LayerControls(key: ValueKey(run.phase), run: run, act: act),
    ],
    MemoryMatrixPhase.review => [
      ChoiceHeading(copy.memoryMatrixCount(run.roundHits, board.tiles.length)),
      const SizedBox(height: 8),
      Text(
        copy.memoryMatrixPositionScore(run.positionHits, board.tiles.length),
      ),
      const SizedBox(height: 12),
      Text(copy.memoryMatrixOriginal),
      const SizedBox(height: 8),
      original,
      const SizedBox(height: 12),
      ..._corrections(copy, run),
    ],
  };
}

class _LayerControls extends StatefulWidget {
  const _LayerControls({super.key, required this.run, required this.act});

  final MemoryMatrixRun run;
  final ValueChanged<String>? act;

  @override
  State<_LayerControls> createState() => _LayerControlsState();
}

class _LayerControlsState extends State<_LayerControls> {
  int _choice = 0;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run;
    final act = widget.act;
    final positions = run.phase == MemoryMatrixPhase.positions;
    final shapes = run.phase == MemoryMatrixPhase.shapes;
    final board = run.board;

    String action(int cell) => positions
        ? MemoryMatrixRun.mark(cell)
        : MemoryMatrixRun.setAttribute(cell, _choice);

    final (heading, instructions, next) = switch (run.phase) {
      MemoryMatrixPhase.positions => (
        copy.memoryMatrixPositions,
        copy.memoryMatrixPositionHelp,
        copy.memoryMatrixNextShapes,
      ),
      MemoryMatrixPhase.shapes => (
        copy.memoryMatrixShapes,
        copy.memoryMatrixLayerHelp,
        copy.memoryMatrixNextTextures,
      ),
      MemoryMatrixPhase.textures => (
        copy.memoryMatrixTextures,
        copy.memoryMatrixLayerHelp,
        copy.memoryMatrixCheck,
      ),
      _ => throw StateError('Expected an editable Memory Matrix layer.'),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(heading),
        const SizedBox(height: 8),
        Text(instructions),
        const SizedBox(height: 8),
        Text(copy.memoryMatrixLayerCount(run.filled, board.tiles.length)),
        if (!positions) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (var index = 0; index < board.attributes; index++)
                ChoiceChip(
                  selected: index == _choice,
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  avatar: ExcludeSemantics(
                    child: shapes
                        ? MemoryMatrixToken(shape: MatrixShape.values[index])
                        : MemoryMatrixToken(
                            shape: MatrixShape.square,
                            texture: MatrixTexture.values[index],
                          ),
                  ),
                  label: Text(
                    shapes
                        ? matrixShapeName(copy, MatrixShape.values[index])
                        : matrixTextureName(copy, MatrixTexture.values[index]),
                  ),
                  onSelected: act == null
                      ? null
                      : (_) => setState(() => _choice = index),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        MemoryMatrixGrid(
          side: board.side,
          marked: run.marks,
          shapes: run.shapes,
          textures: run.textures,
          canChoose: (cell) => run.canApply(action(cell)),
          onChoose: act == null ? null : (cell) => act(action(cell)),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed:
              act != null && run.canApply(MemoryMatrixRun.nextLayerAction)
              ? () => act(MemoryMatrixRun.nextLayerAction)
              : null,
          child: Text(next),
        ),
      ],
    );
  }
}

List<Widget> _corrections(AppLocalizations copy, MemoryMatrixRun run) {
  final board = run.board;
  final shapes = run.shapes;
  final textures = run.textures;
  return [
    for (final entry in board.tiles.entries)
      if (shapes[entry.key] != entry.value.shape ||
          textures[entry.key] != entry.value.texture)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            copy.memoryMatrixCorrection(
              matrixCoordinate(copy, board.side, entry.key),
              shapes[entry.key] == null
                  ? copy.memoryMatrixEmpty
                  : copy.memoryMatrixPair(
                      matrixShapeName(copy, shapes[entry.key]!),
                      matrixTextureName(copy, textures[entry.key]!),
                    ),
              copy.memoryMatrixPair(
                matrixShapeName(copy, entry.value.shape),
                matrixTextureName(copy, entry.value.texture),
              ),
            ),
          ),
        ),
  ];
}
