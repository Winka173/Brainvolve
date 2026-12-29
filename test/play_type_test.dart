import 'package:cognivia/games/framework/play/play.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/stage_game.dart';

const _numbers = [
  'MAT03',
  'MAT04',
  'MAT07',
  'MAT08',
  'MAT10',
  'MAT13',
  'MAT18',
  'MAT20',
];

void main() {
  stageChecks(['MAT02', ..._numbers, 'LAN10', 'LAN11', 'LAN22']);
  stageTargets(['MAT02', ..._numbers, 'LAN10', 'LAN11']);

  Finder key(String text) =>
      find.descendant(of: find.byType(PlayPad), matching: find.text(text));
  String typed(WidgetTester tester) =>
      tester.widget<NumberStage>(find.byType(NumberStage)).slots.first.text;

  testWidgets('keys on the screen and on a keyboard type the same', (
    tester,
  ) async {
    final game = StageGame(tester);
    for (final id in _numbers) {
      await game.open(id);
      await game.press(find.text(game.copy.start));
      if (id == 'MAT08') await game.press(find.text(game.copy.mathSprintStart));
      while (find.byType(NumberStage).evaluate().isEmpty) {
        await game.pressAny([
          game.copy.mentalArithmeticNext,
          game.copy.mentalArithmeticAnswerNow,
        ]);
      }
      await tester.tap(key('4'));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.numpad2);
      await tester.pumpAndSettle();
      expect(typed(tester).replaceAll('%', ''), '42', reason: id);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pumpAndSettle();
      expect(typed(tester).replaceAll('%', ''), '4', reason: id);
      expect(tester.takeException(), isNull, reason: id);
    }
  });

  testWidgets('a keyboard plays on through the rounds', (tester) async {
    final game = StageGame(tester);
    await game.open('MAT03');
    await game.press(find.text(game.copy.start));
    for (var round = 0; round < 3; round++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(game.frame.verdict, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(game.frame.verdict, isNull);
      expect(typed(tester), isEmpty);
    }
    expect((await game.store.activeMultiplication())!.replay().round, 3);
  });
}
