import 'package:cognivia/games/spatial/mental_rotation_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String normalized(Iterable<RotationCell> cells) {
    final points = cells.toList();
    final minX = points.map((cell) => cell.$1).reduce((a, b) => a < b ? a : b);
    final minY = points.map((cell) => cell.$2).reduce((a, b) => a < b ? a : b);
    return (points.map((p) => '${p.$1 - minX},${p.$2 - minY}').toList()..sort())
        .join(';');
  }

  Set<String> orbit(RotationShape shape) => {
    normalized(shape.cells),
    normalized(shape.cells.map((p) => (-p.$2, p.$1))),
    normalized(shape.cells.map((p) => (-p.$1, -p.$2))),
    normalized(shape.cells.map((p) => (p.$2, -p.$1))),
  };

  bool connected(RotationShape shape) {
    final remaining = Set<RotationCell>.of(shape.cells);
    final pending = [remaining.first];
    remaining.remove(remaining.first);
    for (var i = 0; i < pending.length; i++) {
      final (x, y) = pending[i];
      for (final point in [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]) {
        if (remaining.remove(point)) pending.add(point);
      }
    }
    return remaining.isEmpty;
  }

  test(
    '1,000 cases per tier have a single rotational match and a true mirror decoy',
    () {
      final expected = {
        RotationTier.starter: (5, 3),
        RotationTier.standard: (7, 4),
        RotationTier.advanced: (9, 4),
      };
      for (final tier in RotationTier.values) {
        final (size, options) = expected[tier]!;
        for (var seed = 1; seed <= 1000; seed++) {
          final puzzle = RotationPuzzle.generate(seed: seed, tier: tier);
          final replay = RotationPuzzle.generate(seed: seed, tier: tier);
          final source = orbit(puzzle.reference);
          final mirror = orbit(
            RotationShape(puzzle.reference.cells.map((p) => (-p.$1, p.$2))),
          );
          expect(source, hasLength(4));
          expect(source.intersection(mirror), isEmpty);
          expect(puzzle.reference.cells, hasLength(size));
          expect(puzzle.options, hasLength(options));
          expect(puzzle.reference, replay.reference);
          expect(puzzle.options, replay.options);
          final matches = <int>[];
          for (final (index, option) in puzzle.options.indexed) {
            expect(option.cells, hasLength(size));
            expect(connected(option), isTrue);
            if (source.contains(normalized(option.cells))) matches.add(index);
          }
          expect(matches, [puzzle.answerIndex]);
          expect(
            puzzle.options.where(
              (shape) => mirror.contains(normalized(shape.cells)),
            ),
            hasLength(1),
          );
          expect(puzzle.options[puzzle.answerIndex], isNot(puzzle.reference));
          for (var i = 0; i < puzzle.options.length; i++) {
            for (var j = i + 1; j < puzzle.options.length; j++) {
              expect(
                orbit(puzzle.options[i]).intersection(orbit(puzzle.options[j])),
                isEmpty,
              );
            }
          }
        }
      }
    },
  );

  test(
    'valid selections score exactly once and invalid input leaves the same puzzle',
    () {
      final run = RotationRun(seed: 23, tier: RotationTier.starter);
      expect(() => run.submit(-1), throwsRangeError);
      expect(run.answered, 0);
      expect(run.submit(run.puzzle.answerIndex).correct, isTrue);
      expect(
        run
            .submit((run.puzzle.answerIndex + 1) % run.puzzle.options.length)
            .correct,
        isFalse,
      );
      while (!run.complete) {
        run.submit(run.puzzle.answerIndex);
      }
      expect(run.points, 88);
      expect(() => run.submit(0), throwsStateError);
    },
  );
}
