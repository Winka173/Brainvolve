import 'package:cognivia/games/problem_solving/gear_puzzle_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent turn: walks the train mesh by mesh with a running fraction
/// and a direction sign.
(double, int) walk(GearPuzzle p, List<int> teeth, bool idler) {
  var speed = 1.0;
  var sign = 1;
  var current = p.driver;
  for (var a = 0; a < p.axles; a++) {
    final driven = gearSizes[teeth[2 * a]];
    if (idler && a == p.axles - 1) sign = -sign;
    speed *= current / driven;
    sign = -sign;
    if (a < p.axles - 1) current = gearSizes[teeth[2 * a + 1]];
  }
  return (speed, sign);
}

bool fits(GearPuzzle p, List<int> teeth, bool idler) {
  final (speed, sign) = walk(p, teeth, idler);
  return (speed - p.target.over / p.target.under).abs() < 1e-9 &&
      (sign == 1) == p.target.clockwise;
}

void main() {
  test('3,000 seeded decks are reachable by a small share of settings', () {
    for (final tier in GearPuzzleTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = GearPuzzleDeck(seed: seed * 197, tier: tier);
        final repeat = GearPuzzleDeck(seed: seed * 197, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, p) in deck.puzzles.indexed) {
          expect(p.target, repeat.puzzles[index].target);
          expect(p.axles, tier.axles);
          expect(p.target.over == p.target.under, isFalse);
          expect(fits(p, List.filled(p.slots, 0), false), isFalse);
          var good = 0, all = 0;
          for (final (teeth, idler) in p.settings) {
            all++;
            final mine = fits(p, teeth, idler);
            expect(p.meets(teeth, idler), mine);
            if (mine) good++;
          }
          expect(good, greaterThan(0));
          expect(good * 10, lessThanOrEqualTo(all));
        }
      }
    }
  });

  test('setting a working train by taps is graded right', () {
    final deck = GearPuzzleDeck(seed: 61, tier: GearPuzzleTier.advanced);
    final run = GearPuzzleRun(deck);
    for (var round = 0; round < deck.puzzles.length; round++) {
      if (round > 0) expect(run.apply(GearPuzzleRun.advanceAction), isTrue);
      final p = run.puzzle;
      final (teeth, idler) = round == 0
          ? p.settings.firstWhere((s) => !fits(p, s.$1, s.$2) && s.$2)
          : p.settings.firstWhere((s) => fits(p, s.$1, s.$2));
      for (final (slot, size) in teeth.indexed) {
        for (var t = 0; t < size; t++) {
          expect(run.apply(GearPuzzleRun.slotAction(slot)), isTrue);
        }
      }
      if (idler) expect(run.apply(GearPuzzleRun.idlerAction), isTrue);
      expect(run.apply(GearPuzzleRun.checkAction), isTrue);
      expect(run.correct, round != 0);
    }
    expect(run.points, 80);
  });

  test('the practice train needs a 12-tooth gear', () {
    final run = GearPuzzleRun(GearPuzzleDeck.practice());
    expect(run.turn, (over: 3, under: 1, clockwise: false));
    run.apply(GearPuzzleRun.slotAction(0));
    expect(run.turn, (over: 2, under: 1, clockwise: false));
    run.apply(GearPuzzleRun.idlerAction);
    expect(run.turn.clockwise, isTrue);
    run.apply(GearPuzzleRun.idlerAction);
    expect(run.apply(GearPuzzleRun.checkAction), isTrue);
    expect(run.correct, isTrue);
  });
}
