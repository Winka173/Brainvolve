import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import 'memory_grid_rules.dart';

enum MemoryBoardPhase { preview, recall, feedback }

class MemoryBoardView extends StatelessWidget {
  const MemoryBoardView({
    super.key,
    required this.board,
    required this.selected,
    required this.phase,
    required this.round,
    required this.onToggle,
  });

  final MemoryBoard board;
  final Set<int> selected;
  final MemoryBoardPhase phase;

  /// Which round this is, for the board's colour.
  final int round;
  final ValueChanged<int>? onToggle;

  PieceLook _look(int index) {
    final picked = selected.contains(index);
    final target = board.targets.contains(index);
    return switch (phase) {
      MemoryBoardPhase.preview => target ? PieceLook.lit : PieceLook.idle,
      MemoryBoardPhase.recall => picked ? PieceLook.lit : PieceLook.idle,
      MemoryBoardPhase.feedback => switch ((picked, target)) {
        (true, true) => PieceLook.right,
        (false, true) => PieceLook.missed,
        (true, false) => PieceLook.wrong,
        _ => PieceLook.rest,
      },
    };
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final side = board.tier.side;
    final recall = phase == MemoryBoardPhase.recall;
    return PlayGrid(
      count: board.size,
      columns: side,
      maxWidth: 440 / side,
      maxAspect: 1.3,
      builder: (context, index) {
        final (row, column) = (index ~/ side + 1, index % side + 1);
        final look = _look(index);
        return PlayPiece(
          look: look,
          face: PlayTheme.of(context).face(round),
          stays: true,
          // Study time starts with the first frame, so marks are there at once.
          instant: phase == MemoryBoardPhase.preview,
          wave: phase == MemoryBoardPhase.feedback
              ? (row + column - 2) * 30.0
              : 0,
          settles: look == PieceLook.right && index == selected.last,
          selected: recall && onToggle != null ? look == PieceLook.lit : null,
          label: switch (look) {
            PieceLook.lit when !recall => copy.markedCell(row, column),
            PieceLook.right => copy.correctCell(row, column),
            PieceLook.missed => copy.missedCell(row, column),
            PieceLook.wrong => copy.extraCell(row, column),
            _ => copy.cell(row, column),
          },
          tapKey: ValueKey('memory-cell-$index'),
          onTap: recall && onToggle != null ? () => onToggle!(index) : null,
          content: (shown, ink) => switch (shown) {
            PieceLook.lit || PieceLook.missed => DiamondMark(
              ink,
              hollow: shown == PieceLook.missed,
              key: phase == MemoryBoardPhase.preview
                  ? ValueKey('memory-target-$index')
                  : null,
            ),
            _ => null,
          },
        );
      },
    );
  }
}
