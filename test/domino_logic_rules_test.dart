import 'package:cognivia/games/logic/domino_logic_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks can be covered using every tile and all adjacency clues',
    () {
      for (final tier in DominoLogicTier.values) {
        final observed = <String>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = DominoLogicDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final puzzle in deck.puzzles) {
            expect(puzzle.anchors.keys, hasLength(tier.anchors));
            expect(puzzle.edges.map((edge) => edge.equal).toSet(), {
              false,
              true,
            });
            expect(
              puzzle.edges,
              hasLength(2 * puzzle.cells - tier.rows - tier.columns),
            );
            final witness = {
              for (final (tile, placement) in puzzle.witness.indexed)
                tile: placement,
            };
            final used = puzzle.witness.expand(
              (item) => [item.first, item.second],
            );
            expect(used.toSet(), hasLength(puzzle.cells));
            expect(puzzle.matches(puzzle.values(witness)), puzzle.totalChecks);
            expect(_solve(puzzle), isTrue, reason: '${tier.name}/$seed');
            observed.add('${puzzle.tiles}${puzzle.edges}${puzzle.anchors}');
          }
        }
        expect(observed, hasLength(greaterThan(200)));
      }
    },
  );

  test('accepts equivalent orientations, tracks adjacency and undo', () {
    for (final mirror in [false, true]) {
      final run = DominoLogicRun(DominoLogicDeck.practice());
      final first = run.puzzle.witness.first;
      expect(run.apply('0'), isFalse);
      expect(run.apply(DominoLogicRun.chooseTile(0)), isTrue);
      expect(run.apply(DominoLogicRun.chooseCell(first.first)), isTrue);
      expect(run.apply(DominoLogicRun.chooseCell(3)), isFalse);
      expect(run.apply(DominoLogicRun.cancelAction), isTrue);
      for (final (tile, placement) in run.puzzle.witness.indexed) {
        expect(run.apply(DominoLogicRun.chooseTile(tile)), isTrue);
        if (mirror) expect(run.apply(DominoLogicRun.flipAction), isTrue);
        expect(
          run.apply(
            DominoLogicRun.chooseCell(
              mirror ? placement.second : placement.first,
            ),
          ),
          isTrue,
        );
        expect(
          run.apply(
            DominoLogicRun.chooseCell(
              mirror ? placement.first : placement.second,
            ),
          ),
          isTrue,
        );
        expect(run.apply(DominoLogicRun.chooseTile(tile)), isFalse);
      }
      expect(run.apply(DominoLogicRun.undoAction), isTrue);
      expect(run.canApply(DominoLogicRun.gradeAction), isFalse);
      for (final action in [
        DominoLogicRun.chooseTile(2),
        DominoLogicRun.chooseCell(4),
        DominoLogicRun.chooseCell(3),
      ]) {
        expect(run.apply(action), isTrue);
      }
      expect(run.apply(DominoLogicRun.gradeAction), isTrue);
      expect(run.complete, isTrue);
      expect(run.correct, isTrue);
      expect(run.points, 100);
    }
  });

  test('partial credit counts only satisfied anchors and touching edges', () {
    final run = DominoLogicRun(DominoLogicDeck.practice());
    for (final (tile, placement) in run.puzzle.witness.indexed) {
      expect(run.apply(DominoLogicRun.chooseTile(tile)), isTrue);
      if (tile == 0) expect(run.apply(DominoLogicRun.flipAction), isTrue);
      expect(run.apply(DominoLogicRun.chooseCell(placement.first)), isTrue);
      expect(run.apply(DominoLogicRun.chooseCell(placement.second)), isTrue);
    }
    expect(run.apply(DominoLogicRun.gradeAction), isTrue);
    expect(run.complete, isTrue);
    expect(run.correct, isFalse);
    expect(run.hits, 7);
    expect(run.points, 70);
  });
}

bool _solve(DominoPuzzle puzzle) {
  final wide = puzzle.tier.columns;
  final board = List<int?>.filled(puzzle.cells, null);
  final clues = List.generate(puzzle.cells, (_) => <(int, bool)>[]);
  for (final edge in puzzle.edges) {
    clues[edge.first].add((edge.second, edge.equal));
    clues[edge.second].add((edge.first, edge.equal));
  }

  bool accepts(int cell, int value) =>
      (puzzle.anchors[cell] == null || puzzle.anchors[cell] == value) &&
      clues[cell].every((entry) {
        final neighbor = board[entry.$1];
        return neighbor == null || (neighbor == value) == entry.$2;
      });

  bool search(int used) {
    final empty = board.indexOf(null);
    if (empty < 0) return true;
    for (final next in [
      if (empty % wide < wide - 1) empty + 1,
      if (empty + wide < board.length) empty + wide,
    ]) {
      if (board[next] != null) continue;
      final equivalent = <(int, int)>{};
      for (final (tile, (a, b)) in puzzle.tiles.indexed) {
        if ((used >> tile) % 2 == 1) continue;
        for (final (first, second) in [(a, b), if (a != b) (b, a)]) {
          if (!equivalent.add((first, second)) || !accepts(empty, first)) {
            continue;
          }
          board[empty] = first;
          if (accepts(next, second)) {
            board[next] = second;
            if (search(used + (1 << tile))) return true;
            board[next] = null;
          }
          board[empty] = null;
        }
      }
    }
    return false;
  }

  return search(0);
}
