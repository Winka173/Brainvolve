import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum SymmetryTier {
  starter(rounds: 8, size: 4, axes: [MirrorAxis.vertical], choices: 3),
  standard(
    rounds: 10,
    size: 6,
    axes: [MirrorAxis.vertical, MirrorAxis.horizontal],
    choices: 4,
  ),
  advanced(
    rounds: 12,
    size: 6,
    axes: [MirrorAxis.vertical, MirrorAxis.horizontal, MirrorAxis.diagonal],
    choices: 4,
  );

  const SymmetryTier({
    required this.rounds,
    required this.size,
    required this.axes,
    required this.choices,
  });

  final int rounds;
  final int size;
  final List<MirrorAxis> axes;
  final int choices;
}

/// The line the finished figure is symmetric about.
enum MirrorAxis {
  /// Left half given, right half missing.
  vertical,

  /// Top half given, bottom half missing.
  horizontal,

  /// Cells below the main diagonal given, cells above it missing.
  diagonal,
}

typedef Cell = (int, int);

/// Image of a cell across the axis on a square grid of [size].
Cell mirror(MirrorAxis axis, Cell cell, int size) => switch (axis) {
  MirrorAxis.vertical => (cell.$1, size - 1 - cell.$2),
  MirrorAxis.horizontal => (size - 1 - cell.$1, cell.$2),
  MirrorAxis.diagonal => (cell.$2, cell.$1),
};

/// Whether a cell belongs to the given part of the grid.
bool given(MirrorAxis axis, Cell cell, int size) => switch (axis) {
  MirrorAxis.vertical => cell.$2 < size ~/ 2,
  MirrorAxis.horizontal => cell.$1 < size ~/ 2,
  MirrorAxis.diagonal => cell.$1 >= cell.$2,
};

final class SymmetryPuzzle implements ChoiceQuestion {
  SymmetryPuzzle(
    this.size,
    this.axis,
    Iterable<Cell> shown,
    Iterable<Set<Cell>> choices,
    this.answerIndex,
  ) : shown = Set.unmodifiable(shown),
      choices = List.unmodifiable(choices.map(Set<Cell>.unmodifiable));

  final int size;
  final MirrorAxis axis;

  /// Filled cells in the given part.
  final Set<Cell> shown;

  /// Each choice fills the missing part; diagonal cells stay given.
  final List<Set<Cell>> choices;
  @override
  final int answerIndex;

  Set<Cell> get answer => {
    for (final cell in shown)
      if (mirror(axis, cell, size) != cell) mirror(axis, cell, size),
  };

  @override
  int get optionCount => choices.length;
}

final class SymmetryDeck {
  SymmetryDeck({required int seed, required SymmetryTier tier})
    : puzzles = _generate(seed, tier);

  SymmetryDeck.practice()
    : puzzles = List.unmodifiable([
        SymmetryPuzzle(
          4,
          MirrorAxis.vertical,
          const [(0, 0), (1, 1), (2, 0), (2, 1), (3, 1)],
          const [
            {(0, 3), (1, 2), (2, 3), (2, 2), (3, 2)},
            {(0, 2), (1, 3), (2, 2), (2, 3), (3, 3)},
            {(0, 3), (1, 2), (2, 3), (3, 2)},
          ],
          0,
        ),
      ]);

  static const gameId = 'PAT05';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<SymmetryPuzzle> puzzles;

  static List<SymmetryPuzzle> _generate(int seed, SymmetryTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  static String _key(Set<Cell> cells) =>
      (cells.map((c) => '${c.$1}.${c.$2}').toList()..sort()).join(' ');

  static SymmetryPuzzle _build(SeededRandom random, SymmetryTier tier) {
    final size = tier.size;
    while (true) {
      final axis = tier.axes[random.next(tier.axes.length)];
      final region = [
        for (var r = 0; r < size; r++)
          for (var c = 0; c < size; c++)
            if (given(axis, (r, c), size) &&
                mirror(axis, (r, c), size) != (r, c))
              (r, c),
      ];
      final shown = {
        for (final cell in region)
          if (random.next(5) < 2) cell,
      };
      if (shown.length < region.length ~/ 4) continue;
      final answer = {for (final cell in shown) mirror(axis, cell, size)};
      final keys = {_key(answer)};
      final distractors = <Set<Cell>>[];
      void offer(Set<Cell> candidate) {
        if (distractors.length < tier.choices - 1 &&
            candidate.isNotEmpty &&
            keys.add(_key(candidate))) {
          distractors.add(candidate);
        }
      }

      // Plausible mistakes: the half copied without mirroring, the half
      // mirrored across another axis and moved into place, and one cell off.
      offer(
        {
          for (final cell in shown)
            switch (axis) {
              MirrorAxis.vertical => (cell.$1, cell.$2 + size ~/ 2),
              MirrorAxis.horizontal => (cell.$1 + size ~/ 2, cell.$2),
              MirrorAxis.diagonal => (size - 1 - cell.$2, size - 1 - cell.$1),
            },
        }.where((cell) => !given(axis, cell, size)).toSet(),
      );
      final missing = [
        for (var r = 0; r < size; r++)
          for (var c = 0; c < size; c++)
            if (!given(axis, (r, c), size)) (r, c),
      ];
      for (var tries = 0; tries < 12; tries++) {
        final flip = missing[random.next(missing.length)];
        final changed = {...answer};
        if (!changed.remove(flip)) changed.add(flip);
        offer(changed);
      }
      if (distractors.length < tier.choices - 1) continue;
      final choices = [answer, ...distractors];
      final order = List.generate(choices.length, (i) => i);
      random.shuffle(order);
      return SymmetryPuzzle(size, axis, shown, [
        for (final i in order) choices[i],
      ], order.indexOf(0));
    }
  }
}

final class SymmetryRun extends ChoiceRun<SymmetryPuzzle> {
  SymmetryRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  final SymmetryDeck deck;
}
