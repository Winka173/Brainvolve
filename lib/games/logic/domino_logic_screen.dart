import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'domino_logic_rules.dart';
import 'domino_logic_session.dart';

class DominoLogicScreen extends StatelessWidget {
  const DominoLogicScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DominoLogicStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      DominoLogicRun,
      DominoLogicSession,
      DominoLogicConflict
    >(
      initialSeed: initialSeed,
      title: copy.dominoLogicTitle,
      introduction: copy.dominoLogicIntro,
      resultTitle: copy.dominoLogicResult,
      resultSummary: (copy, run) =>
          copy.dominoLogicGrade(run.hits, run.possibleHits),
      tierDescription: (index) {
        final tier = DominoLogicTier.values[index];
        return copy.dominoLogicScope(tier.rounds, tier.columns, tier.rows);
      },
      practice: () => DominoLogicRun(DominoLogicDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeDominoLogic,
        latest: store.latestDominoLogic,
        start: (seed, tier) => store.startDominoLogic(
          seed: seed,
          tier: DominoLogicTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveDominoLogic(session, action, activeMs: elapsed),
        saveTime: store.saveDominoLogicTime,
        discard: store.discardDominoLogic,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  DominoLogicRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final puzzle = run.puzzle;
  final selected = run.tile;
  final first = run.first;
  final placements = run.placements;
  final (firstPip, secondPip) = selected == null
      ? (0, 0)
      : run.flipped
      ? (puzzle.tiles[selected].$2, puzzle.tiles[selected].$1)
      : puzzle.tiles[selected];
  VoidCallback? whenAllowed(String action) =>
      act != null && run.canApply(action) ? () => act(action) : null;
  return [
    ChoiceHeading(copy.dominoLogicBoard),
    const SizedBox(height: 6),
    if (run.reviewing)
      Text(copy.dominoLogicGrade(run.matches, puzzle.totalChecks))
    else ...[
      Text(copy.dominoLogicLegend),
      const SizedBox(height: 7),
      Text(
        selected == null
            ? copy.dominoLogicPickTile
            : first == null
            ? copy.dominoLogicPickFirst(firstPip, secondPip)
            : copy.dominoLogicPickSecond(_cellName(puzzle, first), secondPip),
        style: theme.textTheme.titleSmall?.copyWith(color: colors.primary),
      ),
    ],
    const SizedBox(height: 9),
    _Mosaic(
      run: run,
      focusPip: first == null ? null : firstPip,
      whenAllowed: whenAllowed,
    ),
    if (!run.reviewing) ...[
      const SizedBox(height: 12),
      ChoiceHeading(copy.dominoLogicTray),
      const SizedBox(height: 6),
      Wrap(
        spacing: 7,
        runSpacing: 5,
        children: [
          for (final (tile, values) in puzzle.tiles.indexed)
            MergeSemantics(
              child: Semantics(
                checked: selected == tile,
                child: OutlinedButton(
                  onPressed: whenAllowed(DominoLogicRun.chooseTile(tile)),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(78, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    backgroundColor: selected == tile
                        ? colors.primaryContainer
                        : null,
                  ),
                  child: Text(
                    '${values.$1} | ${values.$2}',
                    semanticsLabel: copy.dominoLogicTile(
                      tile + 1,
                      values.$1,
                      values.$2,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 7),
      Wrap(
        spacing: 6,
        children: [
          if (selected != null) ...[
            TextButton(
              onPressed: whenAllowed(DominoLogicRun.flipAction),
              child: Text(copy.dominoLogicFlip),
            ),
            TextButton(
              onPressed: whenAllowed(DominoLogicRun.cancelAction),
              child: Text(copy.dominoLogicCancel),
            ),
          ] else
            TextButton(
              onPressed: whenAllowed(DominoLogicRun.undoAction),
              child: Text(copy.dominoLogicUndo),
            ),
        ],
      ),
      const SizedBox(height: 6),
      FilledButton(
        onPressed: whenAllowed(DominoLogicRun.gradeAction),
        child: Text(copy.dominoLogicCheck),
      ),
      const SizedBox(height: 6),
      Text(copy.dominoLogicPlaced(placements.length, puzzle.tiles.length)),
    ],
  ];
}

class _Mosaic extends StatelessWidget {
  const _Mosaic({
    required this.run,
    required this.focusPip,
    required this.whenAllowed,
  });

  final DominoLogicRun run;
  final int? focusPip;
  final VoidCallback? Function(String) whenAllowed;

  @override
  Widget build(BuildContext context) {
    final puzzle = run.puzzle;
    final columns = puzzle.tier.columns;
    final rows = puzzle.tier.rows;
    final board = run.board;
    final placements = run.placements;
    final owner = <int, int>{};
    for (final entry in placements.entries) {
      owner[entry.value.first] = entry.key;
      owner[entry.value.second] = entry.key;
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: LayoutBuilder(
          builder: (context, size) {
            const border = 20.0;
            final span = (size.maxWidth - (columns - 1) * border) / columns;
            return Column(
              children: [
                for (var row = 0; row < rows; row++) ...[
                  if (row > 0)
                    Row(
                      children: [
                        for (var column = 0; column < columns; column++) ...[
                          if (column > 0) const SizedBox(width: border),
                          SizedBox(
                            width: span,
                            height: border,
                            child: _edge(
                              context,
                              (row - 1) * columns + column,
                              row * columns + column,
                              board,
                            ),
                          ),
                        ],
                      ],
                    ),
                  Row(
                    children: [
                      for (var column = 0; column < columns; column++) ...[
                        if (column > 0)
                          SizedBox(
                            width: border,
                            height: span,
                            child: _edge(
                              context,
                              row * columns + column - 1,
                              row * columns + column,
                              board,
                            ),
                          ),
                        SizedBox.square(
                          dimension: span,
                          child: _cell(
                            context,
                            row * columns + column,
                            board,
                            owner,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _edge(BuildContext context, int a, int b, List<int?> board) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final edge = run.puzzle.edges.firstWhere(
      (edge) => edge.first == a && edge.second == b,
    );
    final mismatch = run.reviewing && ((board[a] == board[b]) != edge.equal);
    final constraint = edge.equal
        ? copy.dominoLogicEqual(
            _cellName(run.puzzle, a),
            _cellName(run.puzzle, b),
          )
        : copy.dominoLogicDifferent(
            _cellName(run.puzzle, a),
            _cellName(run.puzzle, b),
          );
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: mismatch ? copy.dominoLogicMismatch(constraint) : constraint,
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: mismatch ? colors.errorContainer : null,
            borderRadius: BorderRadius.circular(4),
          ),
          child: SizedBox.square(
            dimension: 19,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                edge.equal ? '=' : '≠',
                style: TextStyle(
                  color: mismatch
                      ? colors.onErrorContainer
                      : colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cell(
    BuildContext context,
    int index,
    List<int?> board,
    Map<int, int> owner,
  ) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final value = board[index];
    final target = run.puzzle.anchors[index];
    final highlighted = run.first == index;
    final mismatch = run.reviewing && target != null && target != value;
    final content = highlighted ? focusPip : value;
    final activate = whenAllowed(DominoLogicRun.chooseCell(index));
    final hue = owner[index];
    final fill = mismatch
        ? colors.errorContainer
        : highlighted
        ? colors.primaryContainer
        : hue == null
        ? colors.surfaceContainerLow
        : hue.isEven
        ? colors.tertiaryContainer
        : colors.secondaryContainer;
    final label = copy.dominoLogicCell(
      _cellName(run.puzzle, index),
      target == null
          ? copy.dominoLogicNoTarget
          : copy.dominoLogicTarget(target),
      content == null ? copy.dominoLogicEmpty : copy.dominoLogicPips(content),
    );
    final face = Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: content == null
              ? Text(
                  _cellName(run.puzzle, index),
                  style: theme.textTheme.labelSmall,
                )
              : CustomPaint(
                  size: const Size.square(24),
                  painter: _Pips(content, colors.onSurface),
                ),
        ),
        if (target != null)
          PositionedDirectional(
            top: 3,
            end: 3,
            child: SizedBox(
              width: 22,
              height: 16,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: mismatch ? colors.error : colors.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$target',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: mismatch ? colors.onError : colors.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (hue != null)
          PositionedDirectional(
            bottom: 3,
            start: 3,
            child: SizedBox.square(
              dimension: 14,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${hue + 1}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(
          color: highlighted || activate != null
              ? colors.primary
              : colors.outlineVariant,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: activate == null
          ? Semantics(
              container: true,
              excludeSemantics: true,
              label: label,
              child: face,
            )
          : TextButton(
              onPressed: activate,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
              ),
              child: Semantics(
                excludeSemantics: true,
                label: label,
                child: face,
              ),
            ),
    );
  }
}

String _cellName(DominoPuzzle puzzle, int index) =>
    '${String.fromCharCode(65 + index % puzzle.tier.columns)}${index ~/ puzzle.tier.columns + 1}';

class _Pips extends CustomPainter {
  const _Pips(this.value, this.color);

  final int value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final dot = Paint()..color = color;
    final plan = switch (value) {
      1 => const [Offset(.5, .5)],
      2 => const [Offset(.25, .25), Offset(.75, .75)],
      3 => const [Offset(.25, .25), Offset(.5, .5), Offset(.75, .75)],
      4 => const [
        Offset(.25, .25),
        Offset(.75, .25),
        Offset(.25, .75),
        Offset(.75, .75),
      ],
      5 => const [
        Offset(.25, .25),
        Offset(.75, .25),
        Offset(.5, .5),
        Offset(.25, .75),
        Offset(.75, .75),
      ],
      _ => const <Offset>[],
    };
    if (value == 0) {
      canvas.drawCircle(
        size.center(Offset.zero),
        3.5,
        dot
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }
    for (final point in plan) {
      canvas.drawCircle(
        Offset(point.dx * size.width, point.dy * size.height),
        2.2,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Pips old) =>
      old.value != value || old.color != color;
}
