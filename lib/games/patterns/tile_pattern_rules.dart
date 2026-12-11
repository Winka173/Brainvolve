import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../speed/color_rush_rules.dart' show RushCategory;

export '../speed/color_rush_rules.dart' show RushCategory;

enum TilePatternTier {
  starter(rounds: 8, size: 3, colours: 2, choices: 3),
  standard(rounds: 10, size: 4, colours: 3, choices: 4),
  advanced(rounds: 12, size: 4, colours: 4, choices: 4);

  const TilePatternTier({
    required this.rounds,
    required this.size,
    required this.colours,
    required this.choices,
  });

  final int rounds;
  final int size;
  final int colours;
  final int choices;
}

/// Edge colours in order: top, right, bottom, left.
final class EdgeTile {
  const EdgeTile(this.top, this.right, this.bottom, this.left);

  final RushCategory top;
  final RushCategory right;
  final RushCategory bottom;
  final RushCategory left;

  List<RushCategory> get edges => [top, right, bottom, left];

  /// The tile turned a quarter clockwise: the left edge moves to the top.
  EdgeTile get turned => EdgeTile(left, top, right, bottom);

  EdgeTile withEdge(int side, RushCategory colour) {
    final next = [...edges]..[side] = colour;
    return EdgeTile(next[0], next[1], next[2], next[3]);
  }

  String get key => edges.map((e) => e.index).join();
}

final class TilePatternPuzzle implements ChoiceQuestion {
  TilePatternPuzzle(
    this.size,
    Iterable<EdgeTile> tiles,
    this.gap,
    Iterable<EdgeTile> choices,
  ) : tiles = List.unmodifiable(tiles),
      choices = List.unmodifiable(choices);

  final int size;

  /// Every tile in the finished tessellation, row by row.
  final List<EdgeTile> tiles;

  /// Index of the empty cell.
  final int gap;
  final List<EdgeTile> choices;

  EdgeTile get answer => tiles[gap];

  /// For each side of the gap, the colour the neighbour shows across it.
  List<RushCategory?> get needs {
    final r = gap ~/ size, c = gap % size;
    return [
      r > 0 ? tiles[gap - size].bottom : null,
      c < size - 1 ? tiles[gap + 1].left : null,
      r < size - 1 ? tiles[gap + size].top : null,
      c > 0 ? tiles[gap - 1].right : null,
    ];
  }

  bool fits(EdgeTile tile) {
    final need = needs;
    return [
      for (var side = 0; side < 4; side++)
        need[side] == null || need[side] == tile.edges[side],
    ].every((ok) => ok);
  }

  @override
  int get answerIndex => choices.indexWhere(fits);
  @override
  int get optionCount => choices.length;
}

final class TilePatternDeck {
  TilePatternDeck({required int seed, required TilePatternTier tier})
    : puzzles = _generate(seed, tier);

  TilePatternDeck.practice() : puzzles = List.unmodifiable([_practice()]);

  static const gameId = 'PAT09';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<TilePatternPuzzle> puzzles;

  static TilePatternPuzzle _practice() {
    const a = RushCategory.amberCircle;
    const b = RushCategory.blueSquare;
    final tiles = _tessellate(
      2,
      [
        [a, b],
        [b, a],
        [a, a],
      ],
      [
        [b, a, b],
        [a, b, a],
      ],
    );
    final answer = tiles[3];
    return TilePatternPuzzle(2, tiles, 3, [
      answer,
      answer.withEdge(0, answer.top == a ? b : a),
      answer.withEdge(3, answer.left == a ? b : a),
    ]);
  }

  /// Builds tiles from horizontal edges (size + 1 rows of size) and vertical
  /// edges (size rows of size + 1), so neighbours always agree.
  static List<EdgeTile> _tessellate(
    int size,
    List<List<RushCategory>> horizontal,
    List<List<RushCategory>> vertical,
  ) => [
    for (var r = 0; r < size; r++)
      for (var c = 0; c < size; c++)
        EdgeTile(
          horizontal[r][c],
          vertical[r][c + 1],
          horizontal[r + 1][c],
          vertical[r][c],
        ),
  ];

  static List<TilePatternPuzzle> _generate(int seed, TilePatternTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  static TilePatternPuzzle _build(SeededRandom random, TilePatternTier tier) {
    final n = tier.size;
    final palette = [...RushCategory.values];
    random.shuffle(palette);
    final colours = palette.take(tier.colours).toList();
    RushCategory pick() => colours[random.next(colours.length)];
    while (true) {
      final tiles = _tessellate(
        n,
        [
          for (var r = 0; r <= n; r++) [for (var c = 0; c < n; c++) pick()],
        ],
        [
          for (var r = 0; r < n; r++) [for (var c = 0; c <= n; c++) pick()],
        ],
      );
      final gap = random.next(n * n);
      final probe = TilePatternPuzzle(n, tiles, gap, const []);
      final answer = probe.answer;
      final constrained = [
        for (var side = 0; side < 4; side++)
          if (probe.needs[side] != null) side,
      ];
      final keys = {answer.key};
      final distractors = <EdgeTile>[];
      void offer(EdgeTile tile) {
        if (distractors.length < tier.choices - 1 &&
            !probe.fits(tile) &&
            keys.add(tile.key)) {
          distractors.add(tile);
        }
      }

      // Plausible mistakes: the right tile turned, and one facing edge wrong.
      var turned = answer;
      for (var turn = 0; turn < 3; turn++) {
        turned = turned.turned;
        offer(turned);
      }
      for (var tries = 0; tries < 12; tries++) {
        final side = constrained[random.next(constrained.length)];
        final others = [
          for (final colour in colours)
            if (colour != answer.edges[side]) colour,
        ];
        offer(answer.withEdge(side, others[random.next(others.length)]));
      }
      if (distractors.length < tier.choices - 1) continue;
      final choices = [answer, ...distractors];
      random.shuffle(choices);
      final puzzle = TilePatternPuzzle(n, tiles, gap, choices);
      if (choices.where(puzzle.fits).length == 1) return puzzle;
    }
  }
}

final class TilePatternRun extends ChoiceRun<TilePatternPuzzle> {
  TilePatternRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  final TilePatternDeck deck;
}
