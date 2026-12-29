import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/problem_solving/link_board.dart';
import 'package:cognivia/games/problem_solving/sokoban_rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/machines.dart';
import 'support/stage_game.dart';

/// Swipes and drawn paths on the boards that take the finger, also at a text
/// size where the page itself can scroll.
void main() {
  Future<StageGame> open(WidgetTester tester, String id, double text) async {
    final game = StageGame(tester);
    await game.open(id, size: const Size(360, 700), text: text);
    await game.press(find.text(game.copy.start));
    return game;
  }

  for (final text in const [1.0, 2.0]) {
    testWidgets('a path follows the finger at x$text', (tester) async {
      final game = await open(tester, 'PRB18', text);
      final run = (await game.store.activeNumberLink())!.replay();
      final path = run.puzzle.solution.first, n = run.puzzle.size;
      final board = find.byType(LinkBoard);
      await tester.ensureVisible(board);
      await tester.pumpAndSettle();
      final box = tester.getRect(
        find.descendant(of: board, matching: find.byType(PlayWell)),
      );
      final pitch = (box.width - 14) / n;
      Offset at(int cell) =>
          box.topLeft +
          const Offset(7, 7) +
          Offset(cell % n + .5, cell ~/ n + .5) * pitch;
      final finger = await tester.startGesture(at(path.first));
      for (final cell in path.skip(1)) {
        await finger.moveTo(at(cell));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await finger.up();
      await tester.pumpAndSettle();
      final after = (await game.store.activeNumberLink())!.replay();
      expect(after.linked(1), isTrue);
      expect(
        tester
            .getRect(
              find.descendant(of: board, matching: find.byType(PlayWell)),
            )
            .top,
        box.top,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a swipe moves the player at x$text', (tester) async {
      final game = await open(tester, 'PRB05', text);
      final before = (await game.store.activeSokoban())!.replay();
      final move = Move.values.firstWhere(
        (m) => m.code == solveMachine(before).first,
      );
      final board = find.byType(PlayScene);
      await tester.ensureVisible(board);
      await tester.pumpAndSettle();
      final finger = await tester.startGesture(tester.getCenter(board));
      for (var i = 0; i < 5; i++) {
        await finger.moveBy(Offset(move.dc * 14, move.dr * 14));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await finger.up();
      await tester.pumpAndSettle();
      final after = (await game.store.activeSokoban())!.replay();
      expect(after.moves, 1);
      expect(after.player, before.level.step(before.player, move));
    });
  }

  testWidgets('a swipe slides the block under the finger', (tester) async {
    final game = await open(tester, 'PRB06', 1);
    final before = (await game.store.activeUnblock())!.replay();
    final actions = solveMachine(before);
    // The first block that is chosen for the solution, or the target.
    final block = [
      for (var i = 0; i < before.blocks.length; i++) i,
    ].firstWhere((i) => i != before.selected);
    expect(actions, isNotEmpty);
    final across = before.blocks[block].across;
    await tester.drag(
      find.byKey(ValueKey('block-$block')),
      across ? const Offset(60, 0) : const Offset(0, 60),
    );
    await tester.pumpAndSettle();
    final after = (await game.store.activeUnblock())!.replay();
    expect(after.selected, block);
  });
}
