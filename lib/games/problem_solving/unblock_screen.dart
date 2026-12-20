import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/puzzle_levels.dart';
import 'sokoban_rules.dart' show Move;
import 'sokoban_screen.dart' show ArrowKeys, SwipeMoves;
import 'unblock_rules.dart';
import 'unblock_session.dart';

class UnblockScreen extends StatelessWidget {
  const UnblockScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.levelStore,
  });

  final int initialSeed;
  final UnblockStore store;
  final PuzzleLevelStore? levelStore;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<UnblockRun, UnblockSession, UnblockConflict>(
      initialSeed: initialSeed,
      levelStore: levelStore,
      levelGameId: UnblockDeck.gameId,
      levelDifficulty: (seed, tier) => UnblockDeck(
        seed: seed,
        tier: UnblockTier.values[tier],
      ).puzzles.fold<int>(0, (sum, p) => sum + p.blocks.length).toDouble(),
      ruleLine: (copy) => copy.ruleUnblock,
      title: copy.unblockTitle,
      introduction: copy.unblockIntro,
      resultTitle: copy.unblockResult,
      resultSummary: (copy, run) =>
          copy.sokobanSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = UnblockTier.values[index];
        return copy.unblockScope(tier.rounds, tier.blockers, tier.minSteps);
      },
      practice: () => UnblockRun(UnblockDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _UnblockBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeUnblock,
        latest: store.latestUnblock,
        start: (seed, tier) =>
            store.startUnblock(seed: seed, tier: UnblockTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveUnblock(session, action, activeMs: elapsed),
        saveTime: store.saveUnblockTime,
        discard: store.discardUnblock,
      ),
    );
  }
}

String blockName(AppLocalizations copy, int index) =>
    index == 0 ? copy.unblockTarget : copy.unblockBlocker(index);

/// A block's place, counting rows and columns from 1.
String blockText(AppLocalizations copy, Block block) => block.across
    ? copy.unblockAcross(
        block.row + 1,
        block.column + 1,
        block.column + block.length,
      )
    : copy.unblockDown(
        block.column + 1,
        block.row + 1,
        block.row + block.length,
      );

class _UnblockBoard extends StatelessWidget {
  const _UnblockBoard(this.run, this.submit);

  final UnblockRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    final selected = run.blocks[run.selected];
    String? slide(Move move) => switch ((move, selected.across)) {
      (Move.left, true) || (Move.up, false) => UnblockRun.backAction,
      (Move.right, true) || (Move.down, false) => UnblockRun.forwardAction,
      _ => null,
    };
    return ArrowKeys(
      onMove: (move) {
        final action = slide(move);
        if (action != null) perform(action)?.call();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChoiceHeading(
            !run.reviewing
                ? copy.unblockPrompt
                : run.correct
                ? copy.sokobanCorrect(run.moves)
                : copy.sokobanIncorrect,
          ),
          const SizedBox(height: 4),
          Text(copy.unblockStatus(blockName(copy, run.selected), run.moves)),
          const SizedBox(height: 8),
          Center(
            child: ExcludeSemantics(
              child: SizedBox.square(
                dimension: 264,
                child: SwipeMoves(
                  onMove: (move) {
                    final action = slide(move);
                    if (action != null) perform(action)?.call();
                  },
                  child: GestureDetector(
                    onTapUp: run.reviewing
                        ? null
                        : (details) {
                            final unit = 264 / boardSize;
                            final cell =
                                (details.localPosition.dy ~/ unit) * boardSize +
                                details.localPosition.dx ~/ unit;
                            for (final (i, block) in run.blocks.indexed) {
                              if (block.cells.contains(cell)) {
                                perform(UnblockRun.selectAction(i))?.call();
                              }
                            }
                          },
                    child: CustomPaint(
                      painter: _BoardPainter(run.blocks, run.selected, colors),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (!run.reviewing) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (i, block) in run.blocks.indexed)
                  ChoiceChip(
                    selected: i == run.selected,
                    onSelected: (_) =>
                        perform(UnblockRun.selectAction(i))?.call(),
                    label: Text(
                      '${blockName(copy, i)}: ${blockText(copy, block)}',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  for (final (move, icon, label) in [
                    (Move.up, Icons.arrow_upward, copy.directionRushUp),
                    (Move.left, Icons.arrow_back, copy.directionRushLeft),
                    (Move.down, Icons.arrow_downward, copy.directionRushDown),
                    (Move.right, Icons.arrow_forward, copy.directionRushRight),
                  ])
                    OutlinedButton.icon(
                      onPressed: slide(move) == null
                          ? null
                          : perform(slide(move)!),
                      icon: Icon(icon),
                      label: Text(copy.unblockSlide(label)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(copy.unblockHelp),
            if (run.exhausted) Text(copy.spatialGridLimit),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: perform(UnblockRun.undoAction),
                  child: Text(copy.sokobanUndo),
                ),
                TextButton(
                  onPressed: perform(UnblockRun.restartAction),
                  child: Text(copy.sokobanRestart),
                ),
              ],
            ),
            OutlinedButton(
              onPressed: perform(UnblockRun.giveUpAction),
              child: Text(copy.sokobanGiveUp),
            ),
          ],
        ],
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter(this.blocks, this.selected, this.colors);

  final List<Block> blocks;
  final int selected;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / boardSize;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = colors.surfaceContainerLow,
    );
    final grid = Paint()
      ..color = colors.outlineVariant
      ..style = PaintingStyle.stroke;
    for (var i = 0; i <= boardSize; i++) {
      canvas.drawLine(Offset(i * unit, 0), Offset(i * unit, size.height), grid);
      canvas.drawLine(Offset(0, i * unit), Offset(size.width, i * unit), grid);
    }
    // The exit on the right of the target's row.
    canvas.drawLine(
      Offset(size.width - 1, exitRow * unit + 4),
      Offset(size.width - 1, (exitRow + 1) * unit - 4),
      Paint()
        ..color = colors.tertiary
        ..strokeWidth = 5,
    );
    for (final (i, block) in blocks.indexed) {
      final rect = Rect.fromLTWH(
        block.column * unit + 3,
        block.row * unit + 3,
        (block.across ? block.length : 1) * unit - 6,
        (block.across ? 1 : block.length) * unit - 6,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        Paint()..color = i == 0 ? colors.error : colors.secondaryContainer,
      );
      if (i == selected) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.inflate(1), const Radius.circular(8)),
          Paint()
            ..color = colors.primary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
      }
      if (i == 0) {
        // A five-pointed star drawn as a path, so no font is needed.
        final star = Path();
        for (var k = 0; k < 10; k++) {
          final radius = k.isEven ? 11.0 : 4.5;
          final angle = -math.pi / 2 + k * math.pi / 5;
          final point =
              rect.center + Offset(math.cos(angle), math.sin(angle)) * radius;
          k == 0
              ? star.moveTo(point.dx, point.dy)
              : star.lineTo(point.dx, point.dy);
        }
        canvas.drawPath(star..close(), Paint()..color = colors.onError);
        continue;
      }
      final text = TextPainter(
        text: TextSpan(
          text: '$i',
          style: TextStyle(
            color: colors.onSecondaryContainer,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, rect.center - Offset(text.width / 2, text.height / 2));
    }
  }

  @override
  bool shouldRepaint(_BoardPainter oldDelegate) =>
      boardKey(oldDelegate.blocks) != boardKey(blocks) ||
      oldDelegate.selected != selected ||
      oldDelegate.colors != colors;
}
