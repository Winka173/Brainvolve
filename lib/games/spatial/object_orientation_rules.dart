import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum ObjectOrientationTier {
  starter(rounds: 8, directions: 4, turns: 0, landmarks: 3),
  standard(rounds: 10, directions: 8, turns: 0, landmarks: 4),
  advanced(rounds: 12, directions: 8, turns: 2, landmarks: 4);

  const ObjectOrientationTier({
    required this.rounds,
    required this.directions,
    required this.turns,
    required this.landmarks,
  });

  final int rounds;

  /// Relative directions offered as answers: four sides or eight with diagonals.
  final int directions;

  /// Turns the traveller makes before answering.
  final int turns;
  final int landmarks;
}

/// Compass headings in eighths of a turn, clockwise from north (up on the map).
enum Heading {
  north,
  northEast,
  east,
  southEast,
  south,
  southWest,
  west,
  northWest,
}

/// Directions relative to the traveller, clockwise from straight ahead.
enum RelativeDirection {
  ahead,
  aheadRight,
  right,
  behindRight,
  behind,
  behindLeft,
  left,
  aheadLeft,
}

enum ObjectOrientationTurn {
  left(-2),
  right(2),
  around(4);

  const ObjectOrientationTurn(this.eighths);
  final int eighths;
}

enum LandmarkShape { star, circle, square, triangle, diamond }

final class Landmark {
  const Landmark(this.shape, this.row, this.column);
  final LandmarkShape shape;
  final int row;
  final int column;
}

final class ObjectOrientationPuzzle implements ChoiceQuestion {
  ObjectOrientationPuzzle({
    required this.row,
    required this.column,
    required this.facing,
    required Iterable<ObjectOrientationTurn> turns,
    required Iterable<Landmark> landmarks,
    required this.target,
    required this.directions,
  }) : turns = List.unmodifiable(turns),
       landmarks = List.unmodifiable(landmarks);

  static const size = 7;

  final int row;
  final int column;
  final Heading facing;
  final List<ObjectOrientationTurn> turns;
  final List<Landmark> landmarks;
  final int target;
  final int directions;

  Landmark get goal => landmarks[target];

  Heading get finalFacing =>
      Heading.values[(facing.index +
              turns.fold<int>(0, (sum, turn) => sum + turn.eighths)) %
          8];

  /// The answer options in clockwise order from straight ahead.
  List<RelativeDirection> get options => [
    for (var index = 0; index < 8; index += 8 ~/ directions)
      RelativeDirection.values[index],
  ];

  RelativeDirection get answer =>
      RelativeDirection.values[(bearing(goal) - finalFacing.index + 8) % 8];

  /// Compass bearing from the traveller to [landmark] in eighths of a turn.
  int bearing(Landmark landmark) {
    final up = row - landmark.row;
    final right = landmark.column - column;
    if (up == 0 && right == 0) throw StateError('Landmark on the traveller.');
    if (up != 0 && right != 0 && up.abs() != right.abs()) {
      throw StateError('Landmark between directions.');
    }
    return const {
      (1, 0): 0,
      (1, 1): 1,
      (0, 1): 2,
      (-1, 1): 3,
      (-1, 0): 4,
      (-1, -1): 5,
      (0, -1): 6,
      (1, -1): 7,
    }[(up.sign, right.sign)]!;
  }

  @override
  int get answerIndex => options.indexOf(answer);
  @override
  int get optionCount => options.length;
}

final class ObjectOrientationDeck {
  ObjectOrientationDeck({
    required int seed,
    required ObjectOrientationTier tier,
  }) : puzzles = _generate(seed, tier);

  ObjectOrientationDeck.practice()
    : puzzles = List.unmodifiable([
        ObjectOrientationPuzzle(
          row: 3,
          column: 3,
          facing: Heading.east,
          turns: const [],
          landmarks: const [
            Landmark(LandmarkShape.star, 1, 3),
            Landmark(LandmarkShape.circle, 3, 6),
          ],
          target: 0,
          directions: 4,
        ),
      ]);

  static const gameId = 'SPA12';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<ObjectOrientationPuzzle> puzzles;

  static List<ObjectOrientationPuzzle> _generate(
    int seed,
    ObjectOrientationTier tier,
  ) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final answers = <RelativeDirection>[];
    final puzzles = <ObjectOrientationPuzzle>[];
    for (var round = 0; round < tier.rounds; round++) {
      final puzzle = _build(random, tier, answers);
      answers.add(puzzle.answer);
      puzzles.add(puzzle);
    }
    return List.unmodifiable(puzzles);
  }

  static ObjectOrientationPuzzle _build(
    SeededRandom random,
    ObjectOrientationTier tier,
    List<RelativeDirection> previous,
  ) {
    const size = ObjectOrientationPuzzle.size;
    final row = 1 + random.next(size - 2);
    final column = 1 + random.next(size - 2);
    final facing = Heading.values[random.next(4) * 2];
    final turns = [
      for (var index = 0; index < tier.turns; index++)
        ObjectOrientationTurn.values[random.next(
          ObjectOrientationTurn.values.length,
        )],
    ];
    final step = 8 ~/ tier.directions;
    final probe = ObjectOrientationPuzzle(
      row: row,
      column: column,
      facing: facing,
      turns: turns,
      landmarks: const [],
      target: 0,
      directions: tier.directions,
    );

    // Cells that lie exactly on an offered relative direction, grouped by bearing.
    final byBearing = <int, List<(int, int)>>{};
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final up = row - r, right = c - column;
        if (up == 0 && right == 0) continue;
        if (up != 0 && right != 0 && up.abs() != right.abs()) continue;
        final bearing = probe.bearing(Landmark(LandmarkShape.star, r, c));
        if ((bearing - probe.finalFacing.index) % step != 0) continue;
        byBearing.putIfAbsent(bearing, () => []).add((r, c));
      }
    }

    // Prefer an answer that differs from the last one so streaks stay short.
    final bearings = byBearing.keys.toList()..sort();
    random.shuffle(bearings);
    final last = previous.lastOrNull;
    bearings.sort((a, b) {
      int rank(int bearing) =>
          RelativeDirection.values[(bearing - probe.finalFacing.index + 8) %
                  8] ==
              last
          ? 1
          : 0;
      return rank(a) - rank(b);
    });
    final chosen = bearings.take(tier.landmarks).toList();
    final shapes = [...LandmarkShape.values];
    random.shuffle(shapes);
    final landmarks = <Landmark>[];
    for (final (index, bearing) in chosen.indexed) {
      final cells = byBearing[bearing]!;
      final (r, c) = cells[random.next(cells.length)];
      landmarks.add(Landmark(shapes[index], r, c));
    }
    return ObjectOrientationPuzzle(
      row: row,
      column: column,
      facing: facing,
      turns: turns,
      landmarks: landmarks,
      target: 0,
      directions: tier.directions,
    );
  }
}

final class ObjectOrientationRun extends ChoiceRun<ObjectOrientationPuzzle> {
  ObjectOrientationRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  final ObjectOrientationDeck deck;
}
