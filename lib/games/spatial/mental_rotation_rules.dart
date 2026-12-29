import 'dart:math' show min, max;

import '../framework/seeded_random.dart';

typedef RotationCell = (int, int);

enum RotationTier {
  starter(cells: 5, options: 3, rounds: 8, turns: [1, 3]),
  standard(cells: 7, options: 4, rounds: 10, turns: [1, 2, 3]),
  advanced(cells: 9, options: 4, rounds: 12, turns: [1, 2, 3]);

  const RotationTier({
    required this.cells,
    required this.options,
    required this.rounds,
    required this.turns,
  });

  final int cells;
  final int options;
  final int rounds;
  final List<int> turns;
}

final class RotationShape {
  RotationShape(Iterable<RotationCell> points) : cells = _normalize(points);

  final List<RotationCell> cells;
  late final int width = cells.map((point) => point.$1).reduce(max) + 1;
  late final int height = cells.map((point) => point.$2).reduce(max) + 1;
  late final String _position = cells
      .map((point) => '${point.$1},${point.$2}')
      .join(';');
  late final String rotationClass = ([
    for (var i = 0; i < 4; i++) rotated(i)._position,
  ]..sort()).first;

  static List<RotationCell> _normalize(Iterable<RotationCell> points) {
    final distinct = points.toSet();
    if (distinct.isEmpty) {
      throw ArgumentError('A rotation figure must contain cells.');
    }
    final left = distinct.map((point) => point.$1).reduce(min);
    final top = distinct.map((point) => point.$2).reduce(min);
    final translated = [for (final (x, y) in distinct) (x - left, y - top)];
    translated.sort((a, b) {
      final row = a.$2.compareTo(b.$2);
      return row == 0 ? a.$1.compareTo(b.$1) : row;
    });
    return List.unmodifiable(translated);
  }

  RotationShape rotated(int turns) => switch (turns % 4) {
    0 => this,
    1 => RotationShape(cells.map((point) => (-point.$2, point.$1))),
    2 => RotationShape(cells.map((point) => (-point.$1, -point.$2))),
    _ => RotationShape(cells.map((point) => (point.$2, -point.$1))),
  };

  RotationShape reflected() =>
      RotationShape(cells.map((point) => (-point.$1, point.$2)));

  @override
  bool operator ==(Object other) =>
      other is RotationShape && _position == other._position;

  @override
  int get hashCode => _position.hashCode;
}

final class RotationPuzzle {
  RotationPuzzle._(
    this.seed,
    this.tier,
    this.reference,
    List<RotationShape> options,
    this.answerIndex,
    this.turns,
  ) : options = List.unmodifiable(options);

  static const gameId = 'SPA01';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  factory RotationPuzzle.generate({
    required int seed,
    required RotationTier tier,
  }) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    for (var attempt = 0; attempt < 25; attempt++) {
      final reference = _grow(tier.cells, random);
      final puzzle = _assemble(seed, tier, reference, random);
      if (puzzle != null) return puzzle;
    }
    final fallback = RotationShape([
      (1, 0),
      (2, 0),
      (0, 1),
      (1, 1),
      for (var row = 2; row < tier.cells - 2; row++) (1, row),
    ]).rotated(random.next(4));
    return _assemble(seed, tier, fallback, random)!;
  }

  final int seed;
  final RotationTier tier;
  final RotationShape reference;
  final List<RotationShape> options;
  final int answerIndex;
  final int turns;

  static RotationShape _grow(int size, SeededRandom random) {
    final cells = <RotationCell>{(0, 0)};
    while (cells.length < size) {
      final boundary = _boundary(cells).toList();
      cells.add(boundary[random.next(boundary.length)]);
    }
    return RotationShape(cells);
  }

  static RotationPuzzle? _assemble(
    int seed,
    RotationTier tier,
    RotationShape reference,
    SeededRandom random,
  ) {
    final mirror = reference.reflected();
    if (reference == reference.rotated(2) ||
        reference.rotationClass == mirror.rotationClass) {
      return null;
    }
    final seen = {reference.rotationClass, mirror.rotationClass};
    final turns = tier.turns[random.next(tier.turns.length)];
    final answer = reference.rotated(turns);
    final options = [answer, mirror.rotated(random.next(4))];
    final removable = reference.cells.toList();
    random.shuffle(removable);
    for (final removed in removable) {
      final remainder = reference.cells.toSet()..remove(removed);
      if (!_connected(remainder)) continue;
      final boundary = _boundary(remainder).toList();
      random.shuffle(boundary);
      for (final added in boundary) {
        final decoy = RotationShape([...remainder, added]);
        if (!seen.add(decoy.rotationClass)) continue;
        options.add(decoy.rotated(random.next(4)));
        if (options.length == tier.options) {
          random.shuffle(options);
          return RotationPuzzle._(
            seed,
            tier,
            reference,
            options,
            options.indexOf(answer),
            turns,
          );
        }
      }
    }
    return null;
  }

  static Set<RotationCell> _boundary(Set<RotationCell> cells) => {
    for (final point in cells)
      for (final neighbor in _neighbors(point))
        if (!cells.contains(neighbor)) neighbor,
  };

  static List<RotationCell> _neighbors(RotationCell point) {
    final (x, y) = point;
    return [(x + 1, y), (x, y + 1), (x - 1, y), (x, y - 1)];
  }

  static bool _connected(Set<RotationCell> points) {
    final visited = {points.first};
    final pending = [points.first];
    for (var i = 0; i < pending.length; i++) {
      for (final neighbor in _neighbors(pending[i])) {
        if (points.contains(neighbor) && visited.add(neighbor)) {
          pending.add(neighbor);
        }
      }
    }
    return visited.length == points.length;
  }
}

typedef RotationResult = ({RotationPuzzle puzzle, int selection, bool correct});

final class RotationRun {
  RotationRun({required this.seed, required this.tier}) {
    RangeError.checkValueInInterval(seed, 1, RotationPuzzle.maxSeed, 'seed');
  }

  static const scoreVersion = 1;

  final int seed;
  final RotationTier tier;
  final _results = <RotationResult>[];
  RotationPuzzle? _puzzle;

  int get answered => _results.length;
  bool get complete => answered == tier.rounds;

  /// Whether each answered round was right, oldest first.
  List<bool> get marks => [for (final result in _results) result.correct];
  int get correct => _results.where((result) => result.correct).length;
  int get points => (100 * correct / tier.rounds).round();

  RotationPuzzle get puzzle {
    if (complete) throw StateError('This run is complete.');
    return _puzzle ??= RotationPuzzle.generate(
      seed: (seed - 1 + answered * 104729) % RotationPuzzle.maxSeed + 1,
      tier: tier,
    );
  }

  static RotationResult grade(RotationPuzzle puzzle, int selection) {
    RangeError.checkValueInInterval(
      selection,
      0,
      puzzle.options.length - 1,
      'selection',
    );
    return (
      puzzle: puzzle,
      selection: selection,
      correct: selection == puzzle.answerIndex,
    );
  }

  RotationResult submit(int selection) {
    final result = grade(puzzle, selection);
    _results.add(result);
    _puzzle = null;
    return result;
  }
}
