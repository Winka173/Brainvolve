import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum MirrorAxis { vertical, horizontal, descending, ascending }

enum MirrorMark { circle, square, diamond }

enum MirrorImageTier {
  starter(6, 4, 3, 3, 2),
  standard(8, 5, 4, 4, 3),
  advanced(10, 6, 6, 5, 4);

  const MirrorImageTier(
    this.rounds,
    this.size,
    this.marks,
    this.options,
    this.axes,
  );
  final int rounds;
  final int size;
  final int marks;
  final int options;
  final int axes;
}

final class MirrorPattern {
  MirrorPattern(this.size, Map<int, MirrorMark> points)
    : points = Map.unmodifiable({
        for (final cell in points.keys.toList()..sort()) cell: points[cell]!,
      });

  final int size;
  final Map<int, MirrorMark> points;
  late final String signature = points.entries
      .map((entry) => '${entry.key}:${entry.value.name}')
      .join(',');

  MirrorPattern reflect(MirrorAxis axis) => MirrorPattern(size, {
    for (final MapEntry(key: cell, value: mark) in points.entries)
      reflectedCell(cell, size, axis): mark,
  });

  MirrorPattern swapFirstTwoKinds() {
    final first = points.entries.first;
    final other = points.entries.firstWhere(
      (entry) => entry.value != first.value,
    );
    return MirrorPattern(size, {
      ...points,
      first.key: other.value,
      other.key: first.value,
    });
  }
}

int reflectedCell(int cell, int size, MirrorAxis axis) {
  final row = cell ~/ size;
  final column = cell % size;
  final (r, c) = switch (axis) {
    MirrorAxis.vertical => (row, size - 1 - column),
    MirrorAxis.horizontal => (size - 1 - row, column),
    MirrorAxis.descending => (column, row),
    MirrorAxis.ascending => (size - 1 - column, size - 1 - row),
  };
  return r * size + c;
}

final class MirrorImagePuzzle implements ChoiceQuestion {
  MirrorImagePuzzle(this.axis, this.reference, Iterable<MirrorPattern> options)
    : options = List.unmodifiable(options);

  final MirrorAxis axis;
  final MirrorPattern reference;
  final List<MirrorPattern> options;
  late final MirrorPattern solution = reference.reflect(axis);

  @override
  late final int answerIndex = options.indexWhere(
    (option) => option.signature == solution.signature,
  );
  @override
  int get optionCount => options.length;
}

final class MirrorImageDeck {
  MirrorImageDeck({required int seed, required MirrorImageTier tier})
    : puzzles = _generate(seed, tier);

  MirrorImageDeck.practice()
    : puzzles = List.unmodifiable([
        _assemble(
          MirrorPattern(4, const {
            0: MirrorMark.circle,
            5: MirrorMark.square,
            12: MirrorMark.diamond,
          }),
          MirrorAxis.vertical,
          3,
          SeededRandom(61),
        ),
        _assemble(
          MirrorPattern(4, const {
            0: MirrorMark.diamond,
            2: MirrorMark.square,
            7: MirrorMark.circle,
          }),
          MirrorAxis.horizontal,
          3,
          SeededRandom(89),
        ),
      ]);

  static const gameId = 'SPA03';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<MirrorImagePuzzle> puzzles;

  static List<MirrorImagePuzzle> _generate(int seed, MirrorImageTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final axes = [
      for (var index = 0; index < tier.rounds; index++)
        MirrorAxis.values[index % tier.axes],
    ];
    random.shuffle(axes);
    return List.unmodifiable([
      for (final axis in axes) _puzzle(tier, axis, random),
    ]);
  }

  static MirrorImagePuzzle _puzzle(
    MirrorImageTier tier,
    MirrorAxis axis,
    SeededRandom random,
  ) {
    final size = tier.size;
    final source = [
      for (var cell = 0; cell < size * size; cell++)
        if (_onSource(cell, size, axis)) cell,
    ];
    random.shuffle(source);
    final marks = [
      for (var index = 0; index < tier.marks; index++)
        MirrorMark.values[index % MirrorMark.values.length],
    ];
    random.shuffle(marks);
    return _assemble(
      MirrorPattern(size, {
        for (var index = 0; index < tier.marks; index++)
          source[index]: marks[index],
      }),
      axis,
      tier.options,
      random,
    );
  }

  static MirrorImagePuzzle _assemble(
    MirrorPattern source,
    MirrorAxis axis,
    int count,
    SeededRandom random,
  ) {
    final correct = source.reflect(axis);
    final candidates = [correct, correct.swapFirstTwoKinds(), source];
    if (count >= 4) {
      final relocated = correct.points.keys.toList();
      random.shuffle(relocated);
      final empty = [
        for (var cell = 0; cell < source.size * source.size; cell++)
          if (!correct.points.containsKey(cell) &&
              cell != reflectedCell(cell, source.size, axis) &&
              _onSource(
                reflectedCell(cell, source.size, axis),
                source.size,
                axis,
              ))
            cell,
      ];
      random.shuffle(empty);
      final points = {...correct.points};
      points[empty.first] = points.remove(relocated.first)!;
      candidates.add(MirrorPattern(source.size, points));
    }
    if (count >= 5) {
      final wrongAxes = MirrorAxis.values
          .where((other) => other != axis)
          .toList();
      random.shuffle(wrongAxes);
      final used = candidates.map((pattern) => pattern.signature).toSet();
      final alternate = wrongAxes
          .map(source.reflect)
          .where((pattern) => !used.contains(pattern.signature))
          .firstOrNull;
      if (alternate != null) {
        candidates.add(alternate);
      } else {
        final points = {...correct.points};
        final from = correct.points.keys.last;
        points[reflectedCell(from, source.size, axis)] = points.remove(from)!;
        candidates.add(MirrorPattern(source.size, points));
      }
    }
    random.shuffle(candidates);
    return MirrorImagePuzzle(axis, source, candidates);
  }

  static bool _onSource(int cell, int size, MirrorAxis axis) {
    final row = cell ~/ size;
    final col = cell % size;
    return switch (axis) {
      MirrorAxis.vertical => 2 * col < size - 1,
      MirrorAxis.horizontal => 2 * row < size - 1,
      MirrorAxis.descending => row < col,
      MirrorAxis.ascending => row + col < size - 1,
    };
  }
}

final class MirrorImageRun extends ChoiceRun<MirrorImagePuzzle> {
  MirrorImageRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  final MirrorImageDeck deck;
}
