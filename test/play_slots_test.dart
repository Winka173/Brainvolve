import 'package:cognivia/games/framework/play/play.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/stage_game.dart';

const _slots = ['LAN02', 'LAN06', 'MAT06', 'MAT14', 'LOG10', 'LAN18'];

void main() {
  stageChecks(_slots);
  stageTargets(_slots);

  List<int?> placed(WidgetTester tester) =>
      tester.widget<PlaySlots>(find.byType(PlaySlots)).at;

  testWidgets('pieces go to their place by a tap and by dragging', (
    tester,
  ) async {
    final game = StageGame(tester);
    await game.open('LAN02');
    await game.practise();
    Finder mover(int i) => find.descendant(
      of: find.byType(PlaySlots),
      matching: find.byWidgetPredicate(
        (w) => w is PlayMover && w.key == ValueKey(i),
      ),
    );
    await tester.tap(mover(0));
    await tester.tap(mover(1));
    await tester.pumpAndSettle();
    expect(placed(tester).take(2), [0, 1], reason: 'both quick taps count');
    // Up to the places, the way a finger does it.
    final drag = await tester.startGesture(tester.getCenter(mover(2)));
    await tester.pump(const Duration(milliseconds: 250));
    await drag.moveTo(tester.getCenter(mover(1)) + const Offset(60, 0));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    expect(placed(tester).take(3), [0, 1, 2]);
    // And home again.
    await tester.tap(mover(2));
    await tester.pumpAndSettle();
    expect(placed(tester)[2], isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a number dropped on a place lands there', (tester) async {
    final game = StageGame(tester);
    await game.open('MAT06');
    await game.practise();
    final slots = tester.widget<PlaySlots>(find.byType(PlaySlots));
    expect(slots.at.every((piece) => piece == null), isTrue);
    slots.onDrop!(
      slots.pieces.indexWhere((p) => int.tryParse(p.text!) != null),
      2,
    );
    await tester.pumpAndSettle();
    expect(placed(tester)[0], isNull);
    expect(placed(tester)[2], isNotNull);
    expect(tester.takeException(), isNull);
  });
}
