import 'package:cognivia/games/framework/play/play.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/own_games.dart';
import 'support/stage_game.dart';

/// Every game with stages of its own, played through its real screen.
/// ONLY=MEM02 (--dart-define) limits the run.
void main() {
  const only = String.fromEnvironment('ONLY');
  final ids = only.isEmpty ? ownGames : only.split(',');

  for (final id in ids) {
    testWidgets('$id plays through without scrolling', (tester) async {
      for (final tier in const [0, 1, 2]) {
        final game = StageGame(tester);
        await game.open(id);
        await OwnDriver(
          tester,
          game.copy,
          game.store,
          id: id,
          tier: tier,
          shot: (name) async {
            expect(tester.takeException(), isNull, reason: '$tier $name');
            final frame = find.byType(PlayFrame);
            if (frame.evaluate().isEmpty) return;
            final scroll = find.descendant(
              of: frame,
              matching: find.byType(Scrollable),
            );
            expect(
              tester
                  .state<ScrollableState>(scroll.first)
                  .position
                  .maxScrollExtent,
              lessThan(1),
              reason: '$tier $name',
            );
            if (game.frame.verdict != null) {
              expect(game.frame.said, isNotEmpty, reason: '$tier $name');
            }
          },
        ).play();
        expect(find.byType(PlayResult), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  stageChecks(ids);
  // Eight squares across 320 px cannot be 48 wide each.
  stageTargets([
    for (final id in ids)
      if (id != 'LOG29') id,
  ]);
}
