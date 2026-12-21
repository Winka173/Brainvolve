import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import 'memory_grid_rules.dart';

enum MemoryBoardPhase { preview, recall, feedback }

enum _Mark { blank, target, pick, correct, missed, extra }

class MemoryBoardView extends StatelessWidget {
  const MemoryBoardView({
    super.key,
    required this.board,
    required this.selected,
    required this.phase,
    required this.onToggle,
  });

  final MemoryBoard board;
  final Set<int> selected;
  final MemoryBoardPhase phase;
  final ValueChanged<int>? onToggle;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final side = board.tier.side;
    return AspectRatio(
      aspectRatio: 1,
      child: GridView.count(
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        primary: false,
        crossAxisCount: side,
        mainAxisSpacing: 7,
        crossAxisSpacing: 7,
        children: List.generate(board.size, (index) {
          final picked = selected.contains(index);
          final target = board.targets.contains(index);
          final mark = switch (phase) {
            MemoryBoardPhase.preview => target ? _Mark.target : _Mark.blank,
            MemoryBoardPhase.recall => picked ? _Mark.pick : _Mark.blank,
            MemoryBoardPhase.feedback => switch ((picked, target)) {
              (true, true) => _Mark.correct,
              (false, true) => _Mark.missed,
              (true, false) => _Mark.extra,
              _ => _Mark.blank,
            },
          };
          final row = index ~/ side + 1;
          final column = index % side + 1;
          final label = switch (mark) {
            _Mark.target => copy.markedCell(row, column),
            _Mark.correct => copy.correctCell(row, column),
            _Mark.missed => copy.missedCell(row, column),
            _Mark.extra => copy.extraCell(row, column),
            _ => copy.cell(row, column),
          };
          final toggle = onToggle;
          final action = phase == MemoryBoardPhase.recall && toggle != null
              ? () => toggle(index)
              : null;
          final (background, foreground, icon) = switch (mark) {
            _Mark.blank => (
              colors.surfaceContainerHighest,
              colors.outline,
              Icons.circle,
            ),
            _Mark.target => (
              colors.primary,
              colors.onPrimary,
              Icons.diamond_outlined,
            ),
            _Mark.pick => (
              colors.secondaryContainer,
              colors.onSecondaryContainer,
              CandyIcons.check,
            ),
            _Mark.correct => (
              colors.primary,
              colors.onPrimary,
              CandyIcons.check,
            ),
            _Mark.missed => (
              colors.primaryContainer,
              colors.onPrimaryContainer,
              Icons.diamond_outlined,
            ),
            _Mark.extra => (
              colors.errorContainer,
              colors.onErrorContainer,
              CandyIcons.cross,
            ),
          };
          final shape = RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
            side: BorderSide(
              color: mark == _Mark.blank || mark == _Mark.pick
                  ? colors.outline
                  : Colors.transparent,
            ),
          );
          return FocusTraversalOrder(
            order: NumericFocusOrder(index.toDouble()),
            child: Semantics(
              label: label,
              selected: action != null ? picked : null,
              button: action != null ? true : null,
              onTap: action,
              child: ExcludeSemantics(
                child: Material(
                  color: background,
                  shape: shape,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('memory-cell-$index'),
                    onTap: action,
                    focusColor: colors.primary.withValues(alpha: 0.26),
                    customBorder: shape,
                    child: Center(
                      child: Icon(
                        icon,
                        key: mark == _Mark.target
                            ? ValueKey('memory-target-$index')
                            : null,
                        size: mark == _Mark.blank ? 5 : 23,
                        color: foreground,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
