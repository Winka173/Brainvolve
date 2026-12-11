import 'package:cognivia/games/problem_solving/chain_reaction_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent chain: steps square by square along each arrow on a grid map.
int fired(ChainBoard b, List<int> arrows) {
  final at = <(int, int), int>{
    for (final (i, cell) in b.cells.indexed) cell: i,
  };
  final seen = {0};
  var current = 0;
  while (true) {
    final (dr, dc) = const [(-1, 0), (0, 1), (1, 0), (0, -1)][arrows[current]];
    var (r, c) = b.cells[current];
    int? hit;
    while (true) {
      r += dr;
      c += dc;
      if (r < 0 || c < 0 || r >= b.size || c >= b.size) break;
      hit = at[(r, c)];
      if (hit != null) break;
    }
    if (hit == null || !seen.add(hit)) return seen.length;
    current = hit;
  }
}

void main() {
  test('3,000 seeded decks start broken and can be completed', () {
    for (final tier in ChainReactionTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = ChainReactionDeck(seed: seed * 193, tier: tier);
        final repeat = ChainReactionDeck(seed: seed * 193, tier: tier);
        expect(deck.boards, hasLength(tier.rounds));
        for (final (index, b) in deck.boards.indexed) {
          expect(b.cells, repeat.boards[index].cells);
          expect(b.cells.toSet(), hasLength(tier.elements));
          expect(b.turnable.where((t) => t), hasLength(tier.turnable));
          expect(b.turnable.first, isFalse);
          expect(fired(b, b.start), lessThan(tier.elements));
          var good = 0;
          for (final arrows in b.arrangements) {
            final mine = fired(b, arrows) == tier.elements;
            expect(b.clears(arrows), mine);
            if (mine) good++;
          }
          expect(good, greaterThan(0));
        }
      }
    }
  });

  test('turning arrows to a working set is graded complete', () {
    final deck = ChainReactionDeck(seed: 61, tier: ChainReactionTier.advanced);
    final run = ChainReactionRun(deck);
    for (var round = 0; round < deck.boards.length; round++) {
      if (round > 0) {
        expect(run.apply(ChainReactionRun.advanceAction), isTrue);
      }
      final target = round == 0
          ? run.board.start
          : run.board.arrangements.firstWhere(run.board.clears);
      for (var i = 0; i < target.length; i++) {
        while (run.arrows[i] != target[i]) {
          expect(run.apply(ChainReactionRun.turnAction(i)), isTrue);
        }
      }
      expect(run.apply(ChainReactionRun.fireAction), isTrue);
      expect(run.correct, round != 0);
    }
    expect(run.points, 80);
  });

  test('fixed elements cannot turn and the practice needs one turn', () {
    final run = ChainReactionRun(ChainReactionDeck.practice());
    expect(run.canApply(ChainReactionRun.turnAction(0)), isFalse);
    expect(run.chain, [0, 1]);
    expect(run.apply(ChainReactionRun.turnAction(1)), isTrue);
    expect(run.chain, [0, 1, 2]);
    expect(run.apply(ChainReactionRun.fireAction), isTrue);
    expect(run.correct, isTrue);
  });
}
