import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  DominoLogicRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final puzzle = run.puzzle;
  final review = run.reviewing;
  final picked = run.tile;
  final first = run.first;
  final (firstPip, secondPip) = picked == null
      ? (0, 0)
      : run.flipped
      ? (puzzle.tiles[picked].$2, puzzle.tiles[picked].$1)
      : puzzle.tiles[picked];
  final brief = PlayAsk.tight(context);
  final step = picked == null
      ? copy.dominoLogicPickTile
      : first == null
      ? copy.dominoLogicPickFirst(firstPip, secondPip)
      : copy.dominoLogicPickSecond(_cellName(puzzle, first), secondPip);
  PlayAsk ask(String line) => PlayAsk(
    copy.dominoLogicPlaced(run.placements.length, puzzle.tiles.length),
    note: copy.dominoLogicLegend,
    line: line,
    brief: brief,
  );
  final grade = copy.dominoLogicGrade(run.matches, puzzle.totalChecks);
  final rows = PlayPad.wrap(
    [
      for (final (tile, values) in puzzle.tiles.indexed)
        PadKey(
          label: copy.dominoLogicTile(tile + 1, values.$1, values.$2),
          selected: picked == tile,
          look: picked == tile ? PieceLook.lit : PieceLook.idle,
          face: PlayTone.letter(tile),
          onTap: act != null && run.canApply(DominoLogicRun.chooseTile(tile))
              ? () => act(DominoLogicRun.chooseTile(tile))
              : null,
          child: (ink) => _Domino(values, ink),
        ),
    ],
    4 * 56,
    least: 50,
  );
  final padHeight = rows.length * 58.0;
  Widget quiet(String action, String label) => TextButton(
    onPressed: act != null && run.canApply(action) ? () => act(action) : null,
    child: Text(label, textAlign: TextAlign.center),
  );
  return PlayRound(
    ask: review && !run.correct ? PlayAsk(grade, brief: brief) : ask(step),
    asks: review
        ? [ask(step)]
        : [
            ask(copy.dominoLogicPickTile),
            ask(copy.dominoLogicPickSecond('A1', 5)),
          ],
    said: review ? saidVerdict(context, run.correct, grade) : null,
    minBoard: puzzle.tier.rows * 56.0 + 14 + padHeight + 14,
    action: FilledButton(
      onPressed: act != null && run.canApply(DominoLogicRun.gradeAction)
          ? () => act(DominoLogicRun.gradeAction)
          : null,
      child: Text(copy.dominoLogicCheck, textAlign: TextAlign.center),
    ),
    extras: Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      children: picked == null
          ? [quiet(DominoLogicRun.undoAction, copy.dominoLogicUndo)]
          : [
              quiet(DominoLogicRun.flipAction, copy.dominoLogicFlip),
              quiet(DominoLogicRun.cancelAction, copy.dominoLogicCancel),
            ],
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) {
        final grid = _Mosaic(
          run: run,
          pip: first == null ? null : firstPip,
          onTap: review ? null : (i) => queue(DominoLogicRun.chooseCell(i)),
        );
        return review
            ? grid
            : BoardAndPad(
                board: grid,
                padHeight: padHeight,
                pad: (beside) => PlayPad(most: 420, rows: rows),
              );
      },
    ),
  );
}

/// The board: a colour for each domino, a small number for a fixed target and
/// "=" or "≠" on the borders between cells.
class _Mosaic extends StatelessWidget {
  const _Mosaic({required this.run, required this.pip, required this.onTap});

  final DominoLogicRun run;

  /// Pips of the half that is already down.
  final int? pip;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    final board = run.board;
    final review = run.reviewing;
    final columns = puzzle.tier.columns;
    final owner = <int, int>{
      for (final entry in run.placements.entries) ...{
        entry.value.first: entry.key,
        entry.value.second: entry.key,
      },
    };
    bool broken(int a, int b, bool equal) =>
        review && (board[a] == board[b]) != equal;
    return Stack(
      children: [
        // The rules of the borders, for screen readers.
        for (final edge in puzzle.edges)
          Positioned(
            left: 0,
            top: 0,
            child: Semantics(
              container: true,
              label: () {
                final rule = edge.equal
                    ? copy.dominoLogicEqual(
                        _cellName(puzzle, edge.first),
                        _cellName(puzzle, edge.second),
                      )
                    : copy.dominoLogicDifferent(
                        _cellName(puzzle, edge.first),
                        _cellName(puzzle, edge.second),
                      );
                return broken(edge.first, edge.second, edge.equal)
                    ? copy.dominoLogicMismatch(rule)
                    : rule;
              }(),
              child: const SizedBox.square(dimension: 1),
            ),
          ),
        Positioned.fill(
          child: PlayCells(
            rows: puzzle.tier.rows,
            columns: columns,
            most: 96,
            selected: run.first,
            solved: run.correct,
            verdict: review && !run.correct
                ? (i) => switch (puzzle.anchors[i]) {
                    final target? => target == board[i],
                    null => null,
                  }
                : null,
            enabled: (i) => run.canApply(DominoLogicRun.chooseCell(i)),
            onTap: onTap,
            overlay: (pitch) => _Borders(
              puzzle: puzzle,
              pitch: pitch,
              broken: broken,
              halves: {
                if (!review || run.correct)
                  for (final entry in run.placements.entries)
                    entry.key: (entry.value.first, entry.value.second),
              },
              style: playText(
                context,
                20,
                display: true,
                color: PlayTone.onFace,
                height: 1,
              ),
            ),
            label: (i) {
              final target = puzzle.anchors[i];
              final value = run.first == i ? pip : board[i];
              return copy.dominoLogicCell(
                _cellName(puzzle, i),
                target == null
                    ? copy.dominoLogicNoTarget
                    : copy.dominoLogicTarget(target),
                value == null
                    ? copy.dominoLogicEmpty
                    : copy.dominoLogicPips(value),
              );
            },
            cell: (i) {
              final value = run.first == i ? pip : board[i];
              final target = puzzle.anchors[i];
              final tile = owner[i] ?? (run.first == i ? run.tile : null);
              return PlayCell(
                face: tile == null ? PlayCell.fixed : PlayTone.letter(tile),
                sunk: value == null,
                value: value,
                content: (ink) => Stack(
                  fit: StackFit.expand,
                  children: [
                    if (value != null)
                      FractionallySizedBox(
                        widthFactor: .62,
                        heightFactor: .62,
                        child: CustomPaint(painter: _Pips(value, ink)),
                      ),
                    if (target != null)
                      Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: PlayTone.onFace,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: SizedBox.square(
                              dimension: 19,
                              child: PieceText(
                                '$target',
                                color: PlayTone.onVerdict,
                                size: 14,
                                pad: EdgeInsets.zero,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The signs on the borders; a broken one turns red and gets a slash.
class _Borders extends CustomPainter {
  const _Borders({
    required this.puzzle,
    required this.pitch,
    required this.broken,
    required this.halves,
    required this.style,
  });

  final DominoPuzzle puzzle;
  final double pitch;
  final bool Function(int a, int b, bool equal) broken;
  final TextStyle style;

  /// The cells of each placed domino, while they show its colour.
  final Map<int, (int, int)> halves;

  @override
  void paint(Canvas canvas, Size size) {
    final columns = puzzle.tier.columns;
    final r = (pitch * .15).clamp(8.0, 13.0);
    final painter = TextPainter(textDirection: TextDirection.ltr);
    Offset middle(int i) =>
        Offset((i % columns + .5) * pitch, (i ~/ columns + .5) * pitch);
    // The two halves of a domino hang together.
    for (final MapEntry(key: tile, value: (a, b)) in halves.entries) {
      final across = (a - b).abs() == 1;
      canvas.drawRect(
        Rect.fromCenter(
          center: (middle(a) + middle(b)) / 2,
          width: pitch * (across ? .16 : .6),
          height: pitch * (across ? .6 : .16),
        ),
        Paint()..color = PlayTone.letter(tile),
      );
    }
    for (final edge in puzzle.edges) {
      final at = (middle(edge.first) + middle(edge.second)) / 2;
      final bad = broken(edge.first, edge.second, edge.equal);
      final box = Rect.fromCircle(center: at, radius: r);
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(bad ? 3 : r)),
        Paint()..color = bad ? PlayTone.wrong : PlayTone.plain,
      );
      painter
        ..text = TextSpan(
          text: edge.equal ? '=' : '≠',
          style: style.copyWith(
            fontSize: r * 1.6,
            color: bad ? PlayTone.onVerdict : PlayTone.onFace,
          ),
        )
        ..layout()
        ..paint(canvas, at - Offset(painter.width / 2, painter.height / 2));
      if (bad) {
        canvas.drawRect(
          box.inflate(2),
          Paint()
            ..color = PlayTone.onVerdict
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
    painter.dispose();
  }

  @override
  bool shouldRepaint(_Borders old) => true;
}

/// Both halves of a domino in the tray.
class _Domino extends StatelessWidget {
  const _Domino(this.values, this.ink);

  final (int, int) values;
  final Color ink;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.ltr,
      spacing: 5,
      children: [
        CustomPaint(
          size: const Size.square(26),
          painter: _Pips(values.$1, ink),
        ),
        ColoredBox(
          color: ink.withValues(alpha: .4),
          child: const SizedBox(width: 2, height: 28),
        ),
        CustomPaint(
          size: const Size.square(26),
          painter: _Pips(values.$2, ink),
        ),
      ],
    ),
  );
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
        size.shortestSide * .15,
        dot
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.shortestSide * .05,
      );
    }
    for (final point in plan) {
      canvas.drawCircle(
        Offset(point.dx * size.width, point.dy * size.height),
        size.shortestSide * .105,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Pips old) =>
      old.value != value || old.color != color;
}
