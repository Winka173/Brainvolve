import 'package:cognivia/games/spatial/tangram_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 silhouettes have an edge-connected exact cover without overlap',
    () {
      for (final tier in TangramTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = TangramDeck(seed: seed, tier: tier);
          final repeat = TangramDeck(seed: seed, tier: tier);
          expect(deck.panels, hasLength(tier.rounds));
          for (final (index, panel) in deck.panels.indexed) {
            final combined = <(int, int, int)>{};
            final areas = <int>[];
            expect(panel.witness, hasLength(tier.pieces.length));
            expect(panel.target, repeat.panels[index].target);
            for (final (id, placement) in panel.witness.indexed) {
              final shape = placement.shape(tier.pieces[id]);
              final polygon = [
                for (final (x, y) in shape.vertices)
                  (x + placement.column, y + placement.row),
              ];
              final points = _triangles(panel.size, polygon);
              expect(points.intersection(combined), isEmpty);
              if (combined.isNotEmpty) {
                expect(
                  points.any((p) => _neighbors(p).any(combined.contains)),
                  isTrue,
                );
              }
              combined.addAll(points);
              areas.add(points.length);
            }
            expect(combined, tanTriangles(panel.target, panel.size).toSet());
            expect(combined.length, areas.fold(0, (a, b) => a + b));
            expect(areas, [
              for (final piece in tier.pieces)
                switch (piece) {
                  TanKind.large => 32,
                  TanKind.medium ||
                  TanKind.square ||
                  TanKind.parallelogram => 16,
                  TanKind.small => 8,
                },
            ]);
          }
        }
      }
    },
  );

  test(
    'overlap and outside placement are rejected and a valid piece can move and be removed',
    () {
      final run = TangramRun(TangramDeck.practice());
      final board = run.panel;
      final first = board.witness.first;
      expect(
        run.apply(
          TangramRun.anchorAction(board.size - 1, board.size - 1, board.size),
        ),
        isTrue,
      );
      expect(run.apply(TangramRun.placeAction), isFalse);
      for (var index = 0; index < first.turns; index++) {
        expect(run.apply(TangramRun.rotateAction), isTrue);
      }
      expect(
        run.apply(TangramRun.anchorAction(first.row, first.column, board.size)),
        isTrue,
      );
      expect(run.apply(TangramRun.placeAction), isTrue);
      expect(
        run.placed[0]!.mask(TanKind.square, board.size),
        first.mask(TanKind.square, board.size),
      );
      expect(
        run.apply(TangramRun.anchorAction(first.row, first.column, board.size)),
        isTrue,
      );
      expect(run.apply(TangramRun.placeAction), isFalse);
      expect(run.apply(TangramRun.pieceAction(0)), isTrue);
      expect(run.apply(TangramRun.removeAction), isTrue);
      expect(run.placed, isEmpty);
    },
  );
}

Set<(int, int, int)> _triangles(int size, List<TanVertex> polygon) => {
  for (var row = 0; row < size; row++)
    for (var col = 0; col < size; col++)
      for (final (side, (x, y)) in const [
        (0.5, 1 / 6),
        (5 / 6, .5),
        (.5, 5 / 6),
        (1 / 6, .5),
      ].indexed)
        if (_inside(polygon, col + x, row + y)) (row, col, side),
};

bool _inside(List<TanVertex> vertices, double x, double y) {
  var included = false;
  for (final (index, a) in vertices.indexed) {
    final b = vertices[(index + 1) % vertices.length];
    if ((a.$2 > y) != (b.$2 > y) &&
        x < (b.$1 - a.$1) * (y - a.$2) / (b.$2 - a.$2) + a.$1) {
      included = !included;
    }
  }
  return included;
}

Iterable<(int, int, int)> _neighbors((int, int, int) triangle) sync* {
  final (row, col, side) = triangle;
  yield (row, col, (side + 1) % 4);
  yield (row, col, (side + 3) % 4);
  yield switch (side) {
    0 => (row - 1, col, 2),
    1 => (row, col + 1, 3),
    2 => (row + 1, col, 0),
    _ => (row, col - 1, 1),
  };
}
