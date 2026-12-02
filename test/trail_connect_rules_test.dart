import 'package:cognivia/games/attention/trail_connect_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks decode to one spaced path and distinct extra nodes', () {
    for (final tier in TrailConnectTier.values) {
      final signatures = <String>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = TrailConnectDeck(seed: seed, tier: tier);
        final duplicate = TrailConnectDeck(seed: seed, tier: tier);
        expect(deck.boards.length, tier.rounds);
        for (final (round, board) in deck.boards.indexed) {
          final known = duplicate.boards[round];
          expect(board.path, known.path);
          expect(board.nodes, known.nodes);
          expect(board.nodes.length, tier.targets + tier.decoys);
          expect(
            board.nodes.keys,
            everyElement(inInclusiveRange(0, tier.side * tier.side - 1)),
          );
          expect(board.nodes.values.toSet().length, board.nodes.length);
          final ordered = board.nodes.entries.toList()
            ..sort((a, b) {
              final order = a.value.ordinal.compareTo(b.value.ordinal);
              if (order != 0) return order;
              return (a.value.letter ? 1 : 0) - (b.value.letter ? 1 : 0);
            });
          final actual = ordered
              .take(tier.targets)
              .map((node) => node.key)
              .toList();
          expect(actual, board.path);
          for (var step = 1; step < actual.length; step++) {
            final a = actual[step - 1];
            final b = actual[step];
            final gap =
                (a ~/ tier.side - b ~/ tier.side).abs() +
                (a % tier.side - b % tier.side).abs();
            expect(gap, greaterThanOrEqualTo(2));
            if (tier.alternating) {
              expect(board.nodes[a]!.letter, isNot(board.nodes[b]!.letter));
            }
          }
          signatures.add(actual.join('/'));
        }
      }
      expect(signatures.length, greaterThan(350));
    }
  });

  test(
    'only an ordered move extends the trail and repeated errors are inert',
    () {
      final run = TrailConnectRun(TrailConnectDeck.practice());
      String select(int cell) => TrailConnectRun.select(cell);
      expect(run.apply(TrailConnectRun.advanceAction), isFalse);
      expect(run.apply(select(0)), isFalse);
      expect(run.apply(select(19)), isTrue);
      expect(run.wrong, 19);
      expect(run.rejected(19), isTrue);
      expect(run.path, isEmpty);
      expect(run.apply(select(19)), isFalse);
      expect(run.apply(select(10)), isTrue);
      expect(run.path, [10]);
      expect(run.apply(select(10)), isFalse);
      expect(run.wrong, isNull);
      expect(run.rejected(19), isFalse);
      expect(run.apply(select(19)), isTrue);
      expect(run.apply(select(13)), isTrue);
      expect(run.apply(select(1)), isTrue);
      expect(run.path, [10, 19, 13, 1]);
      expect(run.complete, isTrue);
      expect(run.correct, isFalse);
      expect(run.apply(TrailConnectRun.advanceAction), isFalse);
      expect(run.apply(select(6)), isFalse);
      expect((run.moves, run.mistakes, run.points), (4, 1, 80));
    },
  );
}
