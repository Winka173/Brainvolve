import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'block_editor.dart';

/// The base grid for the current layer, one button per cell.
class BlockLayerGrid extends StatelessWidget {
  const BlockLayerGrid({
    super.key,
    required this.side,
    required this.cell,
    required this.perform,
  });

  final int side;
  final BlockCellState Function(int) cell;
  final VoidCallback? Function(String) perform;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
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
                            final state = cell(index);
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
                                  BlockEditor.cellAction(index),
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
