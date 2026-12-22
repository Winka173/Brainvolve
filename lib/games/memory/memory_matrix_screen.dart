import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  MemoryMatrixRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final total = run.board.tiles.length;
  final studying = run.phase == MemoryMatrixPhase.study;
  final study = PlayAsk(
    copy.memoryMatrixStudy,
    note: copy.memoryMatrixStudyHelp,
  );
  PlayAsk ask(String title, String help, int filled) => PlayAsk(
    title,
    note: help,
    line: copy.memoryMatrixLayerCount(filled, total),
  );
  PlayAsk positions(int filled) =>
      ask(copy.memoryMatrixPositions, copy.memoryMatrixPositionHelp, filled);
  PlayAsk shapes(int filled) =>
      ask(copy.memoryMatrixShapes, copy.memoryMatrixLayerHelp, filled);
  PlayAsk textures(int filled) =>
      ask(copy.memoryMatrixTextures, copy.memoryMatrixLayerHelp, filled);
  final grade = copy.memoryMatrixCount(
    run.reviewing ? run.roundHits : 0,
    total,
  );
  return PlayRound(
    ask: switch (run.phase) {
      MemoryMatrixPhase.study => study,
      MemoryMatrixPhase.positions => positions(run.filled),
      MemoryMatrixPhase.shapes => shapes(run.filled),
      MemoryMatrixPhase.textures => textures(run.filled),
      MemoryMatrixPhase.review => PlayAsk(
        grade,
        note: copy.memoryMatrixPositionScore(run.positionHits, total),
        line: copy.memoryMatrixOriginal,
      ),
    },
    asks: [study, positions(0), shapes(0), textures(0)],
    said: run.reviewing
        ? saidVerdict(
            context,
            run.correct,
            [grade, ..._corrections(copy, run)].join(' '),
          )
        : null,
    minBoard: run.board.side * 50.0 + 24 + _Layers.palette + 12,
    board: PlayExposure(
      id: run.round,
      duration: studying ? run.deck.exposure : null,
      hide: act == null || !studying
          ? null
          : () => act(MemoryMatrixRun.hideAction),
      builder: (context, shown) => _Layers(run: run, act: act, shown: shown),
    ),
    action: Visibility.maintain(
      visible: !studying,
      child: FilledButton(
        onPressed: act != null && run.canApply(MemoryMatrixRun.nextLayerAction)
            ? () => act(MemoryMatrixRun.nextLayerAction)
            : null,
        child: Text(switch (run.phase) {
          MemoryMatrixPhase.shapes => copy.memoryMatrixNextTextures,
          MemoryMatrixPhase.textures ||
          MemoryMatrixPhase.review => copy.memoryMatrixCheck,
          _ => copy.memoryMatrixNextShapes,
        }),
      ),
    ),
  );
}

/// The grid through all its steps, with the shapes or patterns to choose
/// from above it. Their room is kept from the start.
class _Layers extends StatefulWidget {
  const _Layers({required this.run, required this.act, required this.shown});

  final MemoryMatrixRun run;
  final ValueChanged<String>? act;
  final bool shown;

  static const double palette = 76;

  @override
  State<_Layers> createState() => _LayersState();
}

class _LayersState extends State<_Layers> {
  var _choice = 0;
  late var _phase = widget.run.phase;

  @override
  void didUpdateWidget(_Layers old) {
    super.didUpdateWidget(old);
    if (_phase != widget.run.phase) {
      _phase = widget.run.phase;
      _choice = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run;
    final board = run.board;
    final tiles = board.tiles;
    final original = run.reviewing || widget.shown;
    final positions = run.phase == MemoryMatrixPhase.positions;
    final naming =
        run.phase == MemoryMatrixPhase.shapes ||
        run.phase == MemoryMatrixPhase.textures;
    String action(int cell) => positions
        ? MemoryMatrixRun.mark(cell)
        : MemoryMatrixRun.setAttribute(cell, _choice);
    bool right(int cell) =>
        run.shapes[cell] == tiles[cell]?.shape &&
        run.textures[cell] == tiles[cell]?.texture;
    MatrixShape? shape(int cell) =>
        (original ? tiles[cell]?.shape : null) ??
        (run.phase == MemoryMatrixPhase.study ? null : run.shapes[cell]);
    MatrixTexture? texture(int cell) =>
        (original ? tiles[cell]?.texture : null) ??
        (run.phase == MemoryMatrixPhase.study ? null : run.textures[cell]);
    final grid = RecallGrid(
      run: run,
      send: widget.act,
      count: board.side * board.side,
      columns: board.side,
      instant: true,
      look: (cell) => run.reviewing
          ? tiles.containsKey(cell)
                ? (right(cell) ? PieceLook.right : PieceLook.answer)
                : run.marks.contains(cell)
                ? PieceLook.wrong
                : PieceLook.rest
          : (widget.shown ? tiles.containsKey(cell) : run.marks.contains(cell))
          ? PieceLook.lit
          : PieceLook.idle,
      content: (cell, look, ink) => switch (shape(cell)) {
        final shape? => Padding(
          padding: const EdgeInsets.all(5),
          child: FittedBox(
            child: MemoryMatrixToken(
              shape: shape,
              texture: texture(cell),
              ink: ink,
            ),
          ),
        ),
        null => null,
      },
      label: (cell) {
        final position = matrixCoordinate(copy, board.side, cell);
        return switch ((shape(cell), texture(cell))) {
          (final shape?, final texture?) => copy.memoryMatrixTile(
            position,
            matrixShapeName(copy, shape),
            matrixTextureName(copy, texture),
          ),
          (final shape?, null) => copy.memoryMatrixShaped(
            position,
            matrixShapeName(copy, shape),
          ),
          _ when run.marks.contains(cell) => copy.memoryMatrixMarked(position),
          _ => position,
        };
      },
      toggles: positions,
      action: (cell) => run.canApply(action(cell)) ? action(cell) : null,
    );
    final palette = naming
        ? PlayPad(
            direction: Directionality.of(context),
            most: 440,
            rows: [
              [
                for (var i = 0; i < board.attributes; i++)
                  () {
                    final shapes = run.phase == MemoryMatrixPhase.shapes;
                    final name = shapes
                        ? matrixShapeName(copy, MatrixShape.values[i])
                        : matrixTextureName(copy, MatrixTexture.values[i]);
                    return PadKey(
                      label: name,
                      face: PlayTone.plain,
                      look: i == _choice ? PieceLook.lit : PieceLook.idle,
                      selected: i == _choice,
                      onTap: () => setState(() => _choice = i),
                      child: (ink) => NamedFace(
                        name: name,
                        ink: ink,
                        size: 17,
                        child: MemoryMatrixToken(
                          shape: shapes
                              ? MatrixShape.values[i]
                              : MatrixShape.square,
                          texture: shapes ? null : MatrixTexture.values[i],
                          ink: ink,
                        ),
                      ),
                    );
                  }(),
              ],
            ],
          )
        : null;
    return Column(
      spacing: 12,
      children: [
        SizedBox(height: _Layers.palette, child: palette),
        Expanded(child: grid),
      ],
    );
  }
}

/// What was wrong, cell by cell, for screen readers.
List<String> _corrections(AppLocalizations copy, MemoryMatrixRun run) {
  final board = run.board;
  final shapes = run.shapes;
  final textures = run.textures;
  return [
    for (final MapEntry(key: cell, value: tile) in board.tiles.entries)
      if (shapes[cell] != tile.shape || textures[cell] != tile.texture)
        copy.memoryMatrixCorrection(
          matrixCoordinate(copy, board.side, cell),
          shapes[cell] == null
              ? copy.memoryMatrixEmpty
              : copy.memoryMatrixPair(
                  matrixShapeName(copy, shapes[cell]!),
                  matrixTextureName(copy, textures[cell]!),
                ),
          copy.memoryMatrixPair(
            matrixShapeName(copy, tile.shape),
            matrixTextureName(copy, tile.texture),
          ),
        ),
  ];
}
