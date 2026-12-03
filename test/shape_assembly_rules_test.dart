import 'package:cognivia/games/spatial/shape_assembly_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 exact colored assemblies cover the target with orthogonally connected pieces',
    () {
      var directions = <int>{};
      for (final tier in ShapeAssemblyTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = ShapeAssemblyDeck(seed: seed, tier: tier);
          final repeat = ShapeAssemblyDeck(seed: seed, tier: tier);
          expect(deck.panels, hasLength(tier.rounds));
          for (final (round, panel) in deck.panels.indexed) {
            final reconstructed = <AssemblyCell, AssemblyMark>{};
            expect(panel.target, repeat.panels[round].target);
            expect(panel.pieces, hasLength(tier.pieces));
            for (final (index, piece) in panel.pieces.indexed) {
              final witness = panel.witness[index];
              expect(piece.cells, repeat.panels[round].pieces[index].cells);
              final cells = piece.cells.keys.toSet();
              final reached = {cells.first};
              final queue = [cells.first];
              for (var i = 0; i < queue.length; i++) {
                final (row, col) = queue[i];
                for (final next in [
                  (row + 1, col),
                  (row - 1, col),
                  (row, col + 1),
                  (row, col - 1),
                ]) {
                  if (cells.contains(next) && reached.add(next)) {
                    queue.add(next);
                  }
                }
              }
              expect(reached, cells);
              final adjusted = _apply(piece, witness.turns);
              for (final MapEntry(key: (row, col), value: mark)
                  in adjusted.entries) {
                final destination = (row + witness.row, col + witness.column);
                expect(reconstructed.containsKey(destination), isFalse);
                reconstructed[destination] = mark;
                if (mark.glyph == AssemblyGlyph.triangle) {
                  directions.add(mark.direction);
                }
              }
            }
            expect(reconstructed, panel.target);
          }
        }
      }
      expect(directions, {0, 1, 2, 3});
    },
  );

  test(
    'a rejected drop stays editable and any exact placement is counted once',
    () {
      final run = ShapeAssemblyRun(ShapeAssemblyDeck.practice());
      final board = run.panel;
      final size = board.tier.size;
      expect(
        run.apply(ShapeAssemblyRun.placeAction(size - 1, size - 1, size)),
        isTrue,
      );
      expect(run.rejected, isTrue);
      expect(run.reconstructed, isEmpty);
      for (final position in board.witness) {
        for (var turn = 0; turn < position.turns; turn++) {
          expect(run.apply(ShapeAssemblyRun.rotateAction), isTrue);
        }
        expect(
          run.apply(
            ShapeAssemblyRun.placeAction(position.row, position.column, size),
          ),
          isTrue,
        );
        expect(run.rejected, isFalse);
      }
      expect(run.reconstructed, board.target);
      expect(run.apply(ShapeAssemblyRun.checkAction), isTrue);
      expect(run.complete, isTrue);
      expect(run.correct, isTrue);
      expect(run.points, 100);
    },
  );
}

Map<AssemblyCell, AssemblyMark> _apply(AssemblyPiece piece, int turns) {
  var map = piece.cells;
  for (var step = 0; step < turns; step++) {
    final rows = map.keys.map((cell) => cell.$1);
    final largestRow = rows.reduce((a, b) => a > b ? a : b);
    map = {
      for (final MapEntry(key: (row, col), value: mark) in map.entries)
        (col, largestRow - row): (
          glyph: mark.glyph,
          color: mark.color,
          direction: mark.glyph == AssemblyGlyph.triangle
              ? (mark.direction + 1) % 4
              : 0,
        ),
    };
  }
  return map;
}
