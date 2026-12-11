import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

/// Base index shown at [row], [column] after [turn] quarter turns of the view.
int rotatedCubeIndex(int side, int row, int column, int turn) {
  final last = side - 1;
  final (r, c) = switch (turn % 4) {
    0 => (row, column),
    1 => (last - column, row),
    2 => (last - row, last - column),
    _ => (column, last - row),
  };
  return r * side + c;
}

enum CubeCountingTier {
  starter(side: 3, maxHeight: 2, minimumStacks: 4, rounds: 6),
  standard(side: 4, maxHeight: 3, minimumStacks: 7, rounds: 8),
  advanced(side: 4, maxHeight: 5, minimumStacks: 10, rounds: 10);

  const CubeCountingTier({
    required this.side,
    required this.maxHeight,
    required this.minimumStacks,
    required this.rounds,
  });

  final int side;
  final int maxHeight;
  final int minimumStacks;
  final int rounds;
}

final class CubeCountingPuzzle implements ChoiceQuestion {
  const CubeCountingPuzzle._(
    this.side,
    this.heights,
    this.choices,
    this.answerIndex,
  );

  static const practice = CubeCountingPuzzle._(
    2,
    [2, 1, 1, 0],
    [3, 4, 5, 6],
    1,
  );

  final int side;
  final List<int> heights;
  final List<int> choices;
  @override
  final int answerIndex;

  @override
  int get optionCount => choices.length;

  int get answer => heights.fold(0, (sum, height) => sum + height);
  int get height => heights.reduce((a, b) => a > b ? a : b);

  Set<int> layer(int number) => {
    for (final (position, height) in heights.indexed)
      if (number > 0 && height >= number) position,
  };

  int rotatedIndex(int row, int column, int turn) =>
      rotatedCubeIndex(side, row, column, turn);

  static CubeCountingPuzzle _build(SeededRandom random, CubeCountingTier tier) {
    final side = tier.side;
    final amount = tier.minimumStacks + random.next(3);
    final occupied = <int>{random.next(side * side)};
    final frontier = <int>{..._neighbors(occupied.first, side)};
    while (occupied.length != amount) {
      final position = frontier.elementAt(random.next(frontier.length));
      occupied.add(position);
      frontier.remove(position);
      frontier.addAll(
        _neighbors(position, side).where((cell) => !occupied.contains(cell)),
      );
    }

    final heights = List.filled(side * side, 0);
    for (final position in occupied) {
      heights[position] = 1 + random.next(tier.maxHeight);
    }
    heights[occupied.first] = tier.maxHeight;
    heights[occupied.last] = 1;
    final total = heights.fold(0, (sum, height) => sum + height);
    final top = occupied.length;
    final choices = [
      total,
      top,
      total + 1 + random.next(3),
      total - 1 == top ? total - 2 : total - 1,
    ];
    random.shuffle(choices);
    return CubeCountingPuzzle._(
      side,
      List.unmodifiable(heights),
      List.unmodifiable(choices),
      choices.indexOf(total),
    );
  }

  static Iterable<int> _neighbors(int index, int side) sync* {
    final row = index ~/ side;
    final col = index % side;
    if (row > 0) yield index - side;
    if (row + 1 < side) yield index + side;
    if (col > 0) yield index - 1;
    if (col + 1 < side) yield index + 1;
  }
}

final class CubeCountingDeck {
  CubeCountingDeck({required int seed, required CubeCountingTier tier})
    : puzzles = _generate(seed, tier);
  const CubeCountingDeck.practice()
    : puzzles = const [CubeCountingPuzzle.practice];

  static const gameId = 'SPA02';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<CubeCountingPuzzle> puzzles;

  static List<CubeCountingPuzzle> _generate(int seed, CubeCountingTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable(
      List.generate(
        tier.rounds,
        (_) => CubeCountingPuzzle._build(random, tier),
      ),
    );
  }
}

final class CubeCountingRun extends ChoiceRun<CubeCountingPuzzle> {
  CubeCountingRun(this.deck) : super(deck.puzzles);

  final CubeCountingDeck deck;
  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
}
