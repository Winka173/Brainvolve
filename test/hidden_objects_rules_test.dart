import 'package:cognivia/games/memory/hidden_objects_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 boards keep distinct object identities and exact in-bounds locations',
    () {
      for (final tier in HiddenObjectsTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = HiddenObjectsDeck(seed: seed, tier: tier);
          final again = HiddenObjectsDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          expect(deck.delay.inSeconds, tier.delaySeconds);
          for (final (index, puzzle) in deck.puzzles.indexed) {
            final positions = puzzle.study.map((entry) => entry.cell).toSet();
            final objects = puzzle.study
                .map((entry) => entry.object.id)
                .toSet();
            expect(positions, hasLength(tier.objects));
            expect(objects, hasLength(tier.objects));
            expect(
              positions.every(
                (cell) => cell >= 0 && cell < tier.side * tier.side,
              ),
              isTrue,
            );
            expect(
              positions.map((cell) => cell ~/ tier.side).toSet().length,
              greaterThanOrEqualTo(tier.minRows),
            );
            final binding = {
              for (final entry in puzzle.study) entry.object.id: entry.cell,
            };
            expect({
              for (final entry in puzzle.query) entry.object.id: entry.cell,
            }, binding);
            expect(
              puzzle.query.map((entry) => (entry.object.id, entry.cell)),
              again.puzzles[index].query.map(
                (entry) => (entry.object.id, entry.cell),
              ),
            );
          }
        }
      }
    },
  );

  test('one cell per object and undo never discloses the study location', () {
    final run = HiddenObjectsRun(HiddenObjectsDeck.practice());
    expect(run.apply('0'), isFalse);
    expect(run.apply(HiddenObjectsRun.hideAction), isTrue);
    expect(run.apply('5'), isFalse);
    expect(run.apply(HiddenObjectsRun.revealAction), isTrue);
    expect(run.apply(HiddenObjectsRun.gradeAction), isFalse);
    final first = run.current.cell.toRadixString(36);
    expect(run.apply(first), isTrue);
    expect(run.apply(first), isFalse);
    expect(run.apply(HiddenObjectsRun.undoAction), isTrue);
    expect(run.apply(first), isTrue);
    expect(run.apply('0'), isTrue);
    expect(run.apply(HiddenObjectsRun.gradeAction), isTrue);
    expect(run.roundHits, 1);
    expect(run.points, 50);
    expect(run.complete, isTrue);
  });
}
