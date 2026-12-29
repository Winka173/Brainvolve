import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/puzzle_levels.dart';
import 'sokoban_rules.dart' show Move;
import 'sokoban_screen.dart' show ArrowKeys, SwipeMoves;
import 'machine_round.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  UnblockRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final selected = run.blocks[run.selected];
  String? slide(Move move) => switch ((move, selected.across)) {
    (Move.left, true) || (Move.up, false) => UnblockRun.backAction,
    (Move.right, true) || (Move.down, false) => UnblockRun.forwardAction,
    _ => null,
  };
  const moves = [Move.up, Move.right, Move.down, Move.left];
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.unblockPrompt,
    solved: copy.sokobanCorrect(run.moves),
    failed: copy.sokobanIncorrect,
    note: copy.unblockStatus(blockName(copy, run.selected), run.moves),
    help: MediaQuery.sizeOf(context).shortestSide < 600 && !run.exhausted
        ? null
        : copy.unblockHelp,
    exhausted: run.exhausted,
    undo: (copy.sokobanUndo, UnblockRun.undoAction),
    quiet: [
      (copy.sokobanRestart, UnblockRun.restartAction),
      (copy.sokobanGiveUp, UnblockRun.giveUpAction),
    ],
    minBoard: 362,
    board: (send, press) {
      void push(Move move) {
        final action = slide(move);
        if (action != null) press(action)?.call();
      }

      return ArrowKeys(
        onMove: push,
        child: BoardAndPad(
          padHeight: 58,
          pad: (_) => ArrowPad(
            label: copy.unblockSlide,
            press: (direction) =>
                run.reviewing || slide(moves[direction]) == null
                ? null
                : () => push(moves[direction]),
          ),
          board: _Lot(run: run, send: send, press: press),
        ),
      );
    },
  );
}

/// The lot with its blocks. A tap chooses a block; a swipe slides the block
/// under the finger, or the chosen one when it starts beside them.
class _Lot extends StatefulWidget {
  const _Lot({required this.run, required this.send, required this.press});

  final UnblockRun run;
  final ValueChanged<String> send;
  final MachinePress press;

  @override
  State<_Lot> createState() => _LotState();
}

class _LotState extends State<_Lot> {
  int? _held;

  void _swipe(Move move) {
    final run = widget.run;
    if (run.reviewing) return;
    final held = _held ?? run.selected;
    final across = run.blocks[held].across;
    final forward = move == Move.right || move == Move.down;
    if (across != (move == Move.left || move == Move.right)) return;
    if (held != run.selected) widget.send(UnblockRun.selectAction(held));
    widget.send(forward ? UnblockRun.forwardAction : UnblockRun.backAction);
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run;
    return PlayScene(
      // On a narrow phone the tray gives its edge to the blocks.
      pad: MediaQuery.sizeOf(context).width < 360 ? 0 : 12,
      wrap: (size, scene) => Listener(
        onPointerDown: (event) {
          final unit = size.width / boardSize;
          final cell =
              (event.localPosition.dy ~/ unit) * boardSize +
              event.localPosition.dx ~/ unit;
          final at = run.blocks.indexWhere(
            (block) => block.cells.contains(cell),
          );
          _held = at < 0 ? null : at;
        },
        child: SwipeMoves(onMove: _swipe, child: scene),
      ),
      painter: (size, tone) => _LotPainter(tone),
      layers: (size) {
        final unit = size.width / boardSize;
        return [
          for (final (i, block) in run.blocks.indexed)
            SceneMove(
              key: ValueKey('block-$i'),
              rect: Rect.fromLTWH(
                block.column * unit,
                block.row * unit,
                (block.across ? block.length : 1) * unit,
                (block.across ? 1 : block.length) * unit,
              ),
              child: Semantics(
                container: true,
                button: true,
                selected: i == run.selected,
                label: '${blockName(copy, i)}: ${blockText(copy, block)}',
                excludeSemantics: true,
                onTap: widget.press(UnblockRun.selectAction(i)),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: widget.press(UnblockRun.selectAction(i)),
                  child: Padding(
                    padding: const EdgeInsets.all(2.5),
                    child: _Block(
                      index: i,
                      selected: i == run.selected && !run.reviewing,
                      across: block.across,
                    ),
                  ),
                ),
              ),
            ),
        ];
      },
    );
  }
}

/// A block with the direction it can slide in; the target carries a star.
class _Block extends StatelessWidget {
  const _Block({
    required this.index,
    required this.selected,
    required this.across,
  });

  final int index;
  final bool selected, across;

  @override
  Widget build(BuildContext context) => SceneSlab(
    face: selected
        ? PlayTone.lit
        : index == 0
        ? PlayTone.pop
        : PlayTone.plain,
    child: LayoutBuilder(
      builder: (context, box) {
        final side = box.biggest.shortestSide;
        final grip = Container(
          width: across ? 4 : side * .34,
          height: across ? side * .34 : 4,
          decoration: BoxDecoration(
            color: PlayTone.onFace.withValues(alpha: .45),
            borderRadius: BorderRadius.circular(2),
          ),
        );
        return Flex(
          direction: across ? Axis.horizontal : Axis.vertical,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            grip,
            index == 0
                ? Icon(
                    Icons.star_rounded,
                    color: PlayTone.onFace,
                    size: side * .7,
                  )
                : Text(
                    '$index',
                    textScaler: TextScaler.noScaling,
                    style: playText(
                      context,
                      side * .42,
                      display: true,
                      color: PlayTone.onFace,
                      height: 1.1,
                    ),
                  ),
            grip,
          ],
        );
      },
    ),
  );
}

/// The free places and the way out on the right of the target's row.
class _LotPainter extends CustomPainter {
  const _LotPainter(this.tone);

  final PlayTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / boardSize;
    for (var r = 0; r < boardSize; r++) {
      for (var c = 0; c < boardSize; c++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(c * unit, r * unit, unit, unit).deflate(2.5),
            Radius.circular(unit * .16),
          ),
          Paint()..color = tone.ground.withValues(alpha: r == exitRow ? 1 : .5),
        );
      }
    }
    // The gap in the tray, with an arrow through it.
    final y = (exitRow + .5) * unit;
    canvas.drawRect(
      Rect.fromLTRB(
        size.width,
        y - unit / 2 + 2,
        size.width + 13,
        y + unit / 2 - 2,
      ),
      Paint()..color = tone.ground,
    );
    final pen = Paint()
      ..color = tone.ink
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final tip = Offset(size.width + 9, y);
    canvas
      ..drawLine(tip - const Offset(8, 9), tip, pen)
      ..drawLine(tip - const Offset(8, -9), tip, pen);
  }

  @override
  bool shouldRepaint(_LotPainter old) => old.tone != tone;
}
