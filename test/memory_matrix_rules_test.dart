import 'package:cognivia/games/memory/memory_matrix_rules.dart';
import 'package:cognivia/games/memory/memory_matrix_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks have the stated size, all attributes and shared challenges',
    () {
      for (final tier in MemoryMatrixTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = MemoryMatrixDeck(seed: seed, tier: tier);
          final repeat = MemoryMatrixDeck(seed: seed, tier: tier);
          expect(deck.boards, hasLength(tier.rounds));
          expect(deck.exposure.inMilliseconds, tier.exposureMs);
          for (final (index, board) in deck.boards.indexed) {
            final values = board.tiles.values;
            expect(board.tiles, repeat.boards[index].tiles);
            expect(board.tiles, hasLength(tier.tiles));
            expect(
              board.tiles.keys.every(
                (cell) => cell >= 0 && cell < tier.side * tier.side,
              ),
              isTrue,
            );
            expect(
              values.map((tile) => tile.shape).toSet(),
              hasLength(tier.attributes),
            );
            expect(
              values.map((tile) => tile.texture).toSet(),
              hasLength(tier.attributes),
            );
            expect(
              values.any(
                (first) => values.any(
                  (second) =>
                      first.shape == second.shape &&
                      first.texture != second.texture,
                ),
              ),
              isTrue,
            );
            expect(
              values.any(
                (first) => values.any(
                  (second) =>
                      first.shape != second.shape &&
                      first.texture == second.texture,
                ),
              ),
              isTrue,
            );
          }
        }
      }
    },
  );

  test(
    'layers progress only when full, and a wrong texture earns no point',
    () {
      final run = MemoryMatrixRun(const MemoryMatrixDeck.practice());
      const next = MemoryMatrixRun.nextLayerAction;
      expect(run.apply(MemoryMatrixRun.hideAction), isTrue);
      expect(run.apply(next), isFalse);
      expect(run.apply('0'), isTrue);
      expect(run.apply('0'), isTrue);
      for (final cell in ['1', '4', '7']) {
        expect(run.apply(cell), isTrue);
      }
      expect(run.apply('2'), isFalse);
      expect(run.apply(next), isTrue);
      expect(run.apply('00'), isFalse);
      for (final shape in ['10', '41', '70']) {
        expect(run.apply(shape), isTrue);
      }
      expect(run.apply(next), isTrue);
      expect(run.apply('72'), isFalse);
      for (final texture in ['11', '40', '70']) {
        expect(run.apply(texture), isTrue);
      }
      expect(run.apply(next), isTrue);
      expect(run.complete, isTrue);
      expect(run.positionHits, 3);
      expect(run.roundHits, 2);
      expect(run.points, 67);
    },
  );

  test('checkpoint retains the marked cells and current layer', () {
    var session = MemoryMatrixSession(
      id: '0123456789abcdef0123456789abcdef',
      seed: 1082,
      tier: MemoryMatrixTier.starter,
      actions: const [],
      activeMs: 0,
    );
    for (final action in ['!', '1', '4', '7', '+', '11']) {
      session = session.advance(action, 1000, session.activeMs + 200);
    }
    final reopened = MemoryMatrixSession.decode(session.toRow());
    expect(reopened.replay().phase, MemoryMatrixPhase.shapes);
    expect(reopened.replay().marks, {1, 4, 7});
    expect(reopened.replay().shapes, {1: MatrixShape.square});
    expect(reopened.toRow(), session.toRow());
  });
}
