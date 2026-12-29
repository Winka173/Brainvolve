import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'block_editor.dart';
import 'cube_pictures.dart';
import 'cube_structure_painter.dart';

/// A model or a view in its well, with its name above it and, once judged, a
/// ring and a mark.
class ModelWell extends StatelessWidget {
  const ModelWell({
    super.key,
    required this.title,
    required this.child,
    this.label,
    this.caption,
    this.verdict,
    this.corner,
  });

  final String title;
  final String? label, caption;
  final bool? verdict;
  final Widget child;

  /// A key of 48 in the corner.
  final PadKey? corner;

  @override
  Widget build(BuildContext context) {
    final style = playText(context, 15, height: 1.1);
    final color = verdict == true ? PlayTone.right : PlayTone.wrong;
    Widget line(String text, [bool? verdict]) => SizedBox(
      height: 20,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          spacing: 5,
          children: [
            if (verdict != null)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(verdict ? 10 : 6),
                ),
                child: SizedBox.square(
                  dimension: 20,
                  child: Center(
                    child: VerdictMark(verdict, 1, PlayTone.onVerdict, 11),
                  ),
                ),
              ),
            Text(text, style: style),
          ],
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        Semantics(
          container: true,
          image: true,
          label: label ?? title,
          excludeSemantics: true,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: verdict == null
                  ? null
                  : Border.all(color: color, width: 4),
            ),
            child: PlayWell(
              radius: 18,
              child: Padding(
                padding: const EdgeInsets.all(7),
                child: Column(
                  children: [
                    line(title, verdict),
                    Expanded(child: SizedBox.expand(child: child)),
                    if (caption case final caption?)
                      Padding(
                        padding: EdgeInsets.only(
                          right: corner == null ? 0 : 48,
                        ),
                        child: line(caption),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (corner case final corner?)
          Positioned(
            right: 4,
            bottom: 4,
            width: 50,
            height: 50,
            child: PlayPad(
              rows: [
                [corner],
              ],
            ),
          ),
      ],
    );
  }
}

/// A block model given by the height of its stacks.
class BlockModelWell extends StatelessWidget {
  const BlockModelWell({
    super.key,
    required this.title,
    required this.caption,
    required this.side,
    required this.heights,
    required this.layers,
    required this.face,
    this.turn = 0,
    this.verdict,
    this.corner,
  });

  final String title, caption;
  final int side, layers, turn;
  final List<int> heights;
  final Color face;
  final bool? verdict;
  final PadKey? corner;

  @override
  Widget build(BuildContext context) => ModelWell(
    title: title,
    caption: caption,
    verdict: verdict,
    corner: corner,
    label: AppLocalizations.of(context).blockConstructionModel(
      title,
      caption,
      [
        for (var row = 0; row < side; row++)
          heights.sublist(row * side, (row + 1) * side).join(' '),
      ].join(' · '),
    ),
    child: RepaintBoundary(
      child: CustomPaint(
        painter: CubeStructurePainter.heights(
          side,
          heights,
          turn,
          cubeColors(context, face, showOrientation: true),
          showOrientation: true,
          scale: layers,
        ),
      ),
    ),
  );
}

/// The base with the blocks of one layer, to put them down or take them away.
class LayerGrid extends StatelessWidget {
  const LayerGrid({
    super.key,
    required this.side,
    required this.cell,
    required this.face,
    required this.send,
  });

  final int side;
  final BlockCellState Function(int) cell;
  final Color face;

  /// Null once the model is judged.
  final ValueChanged<String>? send;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return PlayCells(
      rows: side,
      columns: side,
      cellKey: (i) => actionKey(BlockEditor.cellAction(i)),
      onTap: send == null ? null : (i) => send!(BlockEditor.cellAction(i)),
      enabled: (i) =>
          cell(i) == BlockCellState.placed || cell(i) == BlockCellState.open,
      label: (i) => copy.blockConstructionCell(
        i ~/ side + 1,
        i % side + 1,
        switch (cell(i)) {
          BlockCellState.placed => copy.blockConstructionPlaced,
          BlockCellState.covered => copy.blockConstructionCovered,
          BlockCellState.open => copy.blockConstructionOpen,
          BlockCellState.unsupported => copy.blockConstructionUnsupported,
        },
      ),
      cell: (i) => switch (cell(i)) {
        BlockCellState.placed => PlayCell(
          face: face,
          value: 1,
          content: (ink) => CellIcon(Icons.check_rounded, ink, size: .56),
        ),
        BlockCellState.covered => PlayCell.given(
          face: PlayTone.edge(face),
          content: (ink) => CellIcon(Icons.layers_rounded, ink, size: .5),
        ),
        BlockCellState.open => PlayCell(
          content: (ink) =>
              CellIcon(Icons.add_rounded, ink.withValues(alpha: .55), size: .5),
        ),
        BlockCellState.unsupported => PlayCell.bare(
          content: (ink) => CellIcon(Icons.block_rounded, ink, size: .4),
        ),
      },
    );
  }
}

/// One key for each layer; [upright] they stand on each other as the layers
/// do.
class LayerKeys extends StatelessWidget {
  const LayerKeys({
    super.key,
    required this.layers,
    required this.layer,
    required this.press,
    this.upright = false,
  });

  final int layers, layer;
  final MachinePress press;
  final bool upright;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    PadKey key(int i) => PadKey(
      text: copy.blockConstructionLayer(i),
      look: i == layer ? PieceLook.lit : PieceLook.idle,
      face: PlayTone.plain,
      selected: i == layer,
      tapKey: actionKey(BlockEditor.layerAction(i)),
      onTap: press(BlockEditor.layerAction(i)),
    );
    return PlayPad(
      size: 17,
      gap: 6,
      direction: Directionality.of(context),
      rows: upright
          ? [
              for (var i = layers; i > 0; i--) [key(i)],
            ]
          : [
              [for (var i = 1; i <= layers; i++) key(i)],
            ],
    );
  }
}
