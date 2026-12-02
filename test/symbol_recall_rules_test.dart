import 'package:cognivia/games/memory/symbol_recall_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks keep symbols unique and match exact studied outlines', () {
    for (final tier in SymbolRecallTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = SymbolRecallDeck(seed: seed, tier: tier);
        final again = SymbolRecallDeck(seed: seed, tier: tier);
        expect(deck.rounds, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.rounds.indexed) {
          expect(puzzle.study.toSet(), hasLength(tier.studyCount));
          expect(puzzle.tray.toSet(), hasLength(tier.trayCount));
          expect(puzzle.target.length, tier.probeCount);
          expect(
            puzzle.tray.where(puzzle.target.contains).length,
            tier.probeCount,
          );
          expect(
            puzzle.tray.where(
              (symbol) =>
                  puzzle.study.contains(symbol) &&
                  !puzzle.target.contains(symbol),
            ),
            isEmpty,
          );
          expect(again.rounds[index].tray, puzzle.tray);
          expect(again.rounds[index].study, puzzle.study);
          expect(again.rounds[index].target, puzzle.target);
        }
      }
    }
  });

  test(
    'every classified icon contributes once and an unsubmitted choice can be changed',
    () {
      final run = SymbolRecallRun(SymbolRecallDeck.practice());
      expect(run.apply('y'), isFalse);
      expect(run.apply(SymbolRecallRun.hideAction), isTrue);
      for (final (index, item) in run.puzzle.tray.indexed) {
        final known = run.puzzle.target.contains(item);
        if (index == 0) {
          expect(run.apply(known ? 'y' : 'n'), isTrue);
          expect(run.apply(SymbolRecallRun.undoAction), isTrue);
          expect(run.answers, isEmpty);
        }
        expect(run.apply(known == (index != 0) ? 'y' : 'n'), isTrue);
      }
      expect(run.apply(SymbolRecallRun.gradeAction), isTrue);
      expect(run.hits, run.puzzle.tray.length - 1);
      expect(run.points, 75);
      expect(run.complete, isTrue);
    },
  );
}
