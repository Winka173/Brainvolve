import 'package:cognivia/games/framework/buffered_round_input.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/logic/grid_puzzle.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/grid_game_checks.dart';
import 'support/stage_game.dart';

const _others = [
  'LOG17',
  'SPA13',
  'MAT16',
  'MAT17',
  'MAT21',
  'PRB15',
  'PRB16',
  'PAT07',
  'ATT01',
  'ATT03',
  'ATT06',
  'ATT08',
  'ATT14',
  'LAN17',
];
const _puzzles = [
  'LOG21',
  'LOG22',
  'LOG23',
  'LOG24',
  'LOG25',
  'LOG26',
  'LOG27',
  'LOG28',
];

void main() {
  stageChecks([..._puzzles, ..._others]);
  // Letters stand as close as on a phone's own keyboard: at least 32 wide.
  stageTargets([..._others]..remove('LAN17'));
  // At 320 px the nonogram's clues leave 44 for a cell, the most that fits.
  stageTargets([..._puzzles]..remove('LOG21'));

  Finder cell(int i) => find
      .descendant(
        of: find.byType(PlayCells),
        matching: find.byType(GestureDetector),
      )
      .at(i);

  testWidgets('a solved grid keeps its colours, a wrong one is marked', (
    tester,
  ) async {
    final game = StageGame(tester);
    await game.open('LOG23');
    await game.press(find.text(game.copy.tutorial));
    GridPuzzleRun run() =>
        tester
                .widget<BufferedRoundInput>(
                  find.byType(BufferedRoundInput).first,
                )
                .run
            as GridPuzzleRun;
    await game.press(find.text(game.copy.gridCheck));
    expect(find.text(game.copy.gridChecked), findsOneWidget);
    expect(find.byType(VerdictMark), findsWidgets);
    await game.press(find.text(game.copy.practiceDone));
    await game.press(find.text(game.copy.tutorial));
    for (final action in solveActions(run())) {
      await tester.tap(cell(action.codeUnitAt(0) - 48));
      await tester.pumpAndSettle();
    }
    await game.press(find.text(game.copy.gridCheck));
    expect(find.text(game.copy.gridSolved), findsOneWidget);
    expect(find.byType(VerdictMark), findsNothing);
  });

  testWidgets('fast taps are all kept, in order', (tester) async {
    final game = StageGame(tester);
    await game.open('LOG21');
    await game.press(find.text(game.copy.start));
    for (var i = 0; i < 5; i++) {
      await tester.tap(cell(i));
    }
    await tester.pumpAndSettle();
    final saved = (await game.store.activeNonogram())!.replay();
    expect(saved.cells.take(5), everyElement(1));
  });

  testWidgets('the keyboard moves over the grid and types values', (
    tester,
  ) async {
    final game = StageGame(tester);
    await game.open('LOG24');
    await game.press(find.text(game.copy.start));
    final run = (await game.store.activeFutoshiki())!.replay();
    final open = [
      for (var i = 0; i < 16; i++)
        if (!run.isGiven(i)) i,
    ].first;
    // Tab reaches the grid; the arrows then move inside it.
    for (var i = 0; i < 4; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    Focus.of(
      tester.element(find.byType(CellText).first),
      scopeOk: true,
    ).requestFocus();
    await tester.pump();
    for (var r = 0; r < open ~/ 4; r++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    }
    for (var c = 0; c < open % 4; c++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pumpAndSettle();
    var saved = (await game.store.activeFutoshiki())!.replay();
    expect(saved.selected, open);
    expect(saved.cells[open], 3);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    saved = (await game.store.activeFutoshiki())!.replay();
    expect(saved.cells[open], 0);
  });

  testWidgets('a finished hint fills the cell in one go', (tester) async {
    final game = StageGame(tester);
    await game.open('LOG24');
    await game.press(find.text(game.copy.start));
    final before = (await game.store.activeFutoshiki())!.replay();
    await game.press(find.text(game.copy.gridHint));
    await game.press(find.text(game.copy.gridHint));
    await game.press(find.text(game.copy.gridHintFill));
    final after = (await game.store.activeFutoshiki())!.replay();
    final changed = [
      for (var i = 0; i < 16; i++)
        if (before.cells[i] != after.cells[i]) i,
    ];
    expect(changed, hasLength(1));
    expect(after.cellRight(changed.single), isTrue);
  });
}
