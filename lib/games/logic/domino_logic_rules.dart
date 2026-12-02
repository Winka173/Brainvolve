import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

typedef Domino = (int, int);
typedef DominoPlacement = ({int first, int second, bool flipped});
typedef DominoEdge = ({int first, int second, bool equal});

enum DominoLogicTier {
  starter(4, 2, 3, 3, 3),
  standard(5, 3, 4, 4, 4),
  advanced(6, 4, 4, 5, 4);

  const DominoLogicTier(
    this.rounds,
    this.rows,
    this.columns,
    this.pips,
    this.anchors,
  );

  final int rounds;
  final int rows;
  final int columns;
  final int pips;
  final int anchors;
}

final class DominoPuzzle {
  DominoPuzzle({
    required this.tier,
    required Iterable<Domino> tiles,
    required Map<int, int> anchors,
    required Iterable<DominoEdge> edges,
    required Iterable<DominoPlacement> witness,
  }) : tiles = List.unmodifiable(tiles),
       anchors = Map.unmodifiable(anchors),
       edges = List.unmodifiable(edges),
       witness = List.unmodifiable(witness);

  final DominoLogicTier tier;
  final List<Domino> tiles;
  final Map<int, int> anchors;
  final List<DominoEdge> edges;
  final List<DominoPlacement> witness;

  int get cells => tier.rows * tier.columns;
  int get totalChecks => anchors.length + edges.length;

  bool adjacent(int a, int b) =>
      (a ~/ tier.columns - b ~/ tier.columns).abs() +
          (a % tier.columns - b % tier.columns).abs() ==
      1;

  List<int?> values(Map<int, DominoPlacement> board) {
    final pips = List<int?>.filled(cells, null);
    for (final entry in board.entries) {
      final (a, b) = tiles[entry.key];
      final placement = entry.value;
      pips[placement.first] = placement.flipped ? b : a;
      pips[placement.second] = placement.flipped ? a : b;
    }
    return pips;
  }

  int matches(List<int?> board) =>
      anchors.entries
          .where((anchor) => board[anchor.key] == anchor.value)
          .length +
      edges
          .where(
            (edge) =>
                board[edge.first] != null &&
                board[edge.second] != null &&
                (board[edge.first] == board[edge.second]) == edge.equal,
          )
          .length;
}

final class DominoLogicDeck {
  DominoLogicDeck({required int seed, required DominoLogicTier tier})
    : puzzles = _generate(seed, tier);

  DominoLogicDeck.practice()
    : puzzles = List.unmodifiable([
        DominoPuzzle(
          tier: DominoLogicTier.starter,
          tiles: [(0, 2), (1, 0), (2, 1)],
          anchors: const {0: 1, 3: 1, 5: 2},
          edges: const [
            (first: 0, second: 1, equal: false),
            (first: 1, second: 2, equal: true),
            (first: 0, second: 3, equal: true),
            (first: 1, second: 4, equal: false),
            (first: 2, second: 5, equal: false),
            (first: 3, second: 4, equal: false),
            (first: 4, second: 5, equal: true),
          ],
          witness: const [
            (first: 2, second: 5, flipped: false),
            (first: 0, second: 1, flipped: false),
            (first: 4, second: 3, flipped: false),
          ],
        ),
      ]);

  static const gameId = 'LOG18';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<DominoPuzzle> puzzles;

  static List<DominoPuzzle> _generate(int seed, DominoLogicTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var index = 0; index < tier.rounds; index++) _make(random, tier),
    ]);
  }

  static DominoPuzzle _make(SeededRandom random, DominoLogicTier tier) {
    final count = tier.rows * tier.columns;
    final edges = [
      for (var cell = 0; cell < count; cell++) ...[
        if ((cell + 1) % tier.columns != 0) (cell, cell + 1),
        if (cell + tier.columns < count) (cell, cell + tier.columns),
      ],
    ];
    final placement = List<DominoPlacement>.generate(
      count ~/ 2,
      (_) => (first: -1, second: -1, flipped: false),
    );
    final neighbors = List.generate(
      count,
      (cell) => [
        for (final (a, b) in edges)
          if (cell == a) b else if (cell == b) a,
      ],
    );
    final full = (1 << count) - 1;
    bool fill(int occupied, int index) {
      if (occupied == full) return true;
      final cell = Iterable.generate(
        count,
      ).firstWhere((cell) => occupied & (1 << cell) == 0);
      final possible = [
        for (final neighbor in neighbors[cell])
          if (occupied & (1 << neighbor) == 0) neighbor,
      ];
      random.shuffle(possible);
      for (final option in possible) {
        final reverse = random.next(2) == 0;
        placement[index] = (
          first: reverse ? option : cell,
          second: reverse ? cell : option,
          flipped: false,
        );
        if (fill(occupied | (1 << cell) | (1 << option), index + 1)) {
          return true;
        }
      }
      return false;
    }

    if (!fill(0, 0)) throw StateError('The domino board cannot be covered.');
    random.shuffle(placement);
    final values = List.generate(count, (_) => random.next(tier.pips + 1));
    final chosenEdges = edges.toList();
    random.shuffle(chosenEdges);
    // Force a few adjacent equalities while leaving the remaining values free.
    for (final (a, b) in chosenEdges.take(count ~/ 3)) {
      values[b] = values[a];
    }
    final (sameFirst, sameSecond) = chosenEdges.first;
    values[sameSecond] = values[sameFirst];
    if (values.every((value) => value == values[sameFirst])) {
      final different = Iterable.generate(
        count,
      ).firstWhere((cell) => cell != sameFirst && cell != sameSecond);
      values[different] = (values[sameFirst] + 1) % (tier.pips + 1);
    }
    final anchorCells = List.generate(count, (index) => index);
    random.shuffle(anchorCells);
    return DominoPuzzle(
      tier: tier,
      tiles: placement.map(
        (entry) => (values[entry.first], values[entry.second]),
      ),
      anchors: {
        for (final cell in anchorCells.take(tier.anchors)) cell: values[cell],
      },
      edges: edges.map(
        (edge) => (
          first: edge.$1,
          second: edge.$2,
          equal: values[edge.$1] == values[edge.$2],
        ),
      ),
      witness: placement,
    );
  }
}

final class DominoLogicRun implements RoundRun {
  DominoLogicRun(this.deck);

  static const scoreVersion = 1;
  static const flipAction = '!';
  static const cancelAction = '?';
  static const undoAction = '_';
  static const gradeAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final DominoLogicDeck deck;
  final _placements = <int, DominoPlacement>{};
  int? _tile;
  int? _first;
  var _flipped = false;
  var _round = 0;
  var _hits = 0;
  var _reviewing = false;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && matches == puzzle.totalChecks;
  @override
  int get points => (100 * hits / possibleHits).round();

  DominoPuzzle get puzzle => deck.puzzles[round];
  Map<int, DominoPlacement> get placements => Map.unmodifiable(_placements);
  List<int?> get board => puzzle.values(_placements);
  int? get tile => _tile;
  int? get first => _first;
  bool get flipped => _flipped;
  int get matches => puzzle.matches(board);
  int get hits => _hits;
  int get possibleHits =>
      deck.puzzles.fold(0, (sum, puzzle) => sum + puzzle.totalChecks);

  static String chooseTile(int tile) => (tile + 16).toRadixString(36);
  static String chooseCell(int cell) => cell.toRadixString(36);

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    switch (action) {
      case flipAction:
        return _tile != null &&
            puzzle.tiles[_tile!].$1 != puzzle.tiles[_tile!].$2;
      case cancelAction:
        return _tile != null;
      case undoAction:
        return _tile == null && _placements.isNotEmpty;
      case gradeAction:
        return _tile == null && _placements.length == puzzle.tiles.length;
    }
    final value = int.tryParse(action, radix: 36);
    if (value == null || value < 0 || value.toRadixString(36) != action) {
      return false;
    }
    if (value >= 16) {
      final tile = value - 16;
      return _first == null &&
          tile < puzzle.tiles.length &&
          !_placements.containsKey(tile);
    }
    if (_tile == null || value >= puzzle.cells) return false;
    final grid = board;
    if (grid[value] != null) return false;
    final first = _first;
    if (first != null) return puzzle.adjacent(first, value);
    return grid.indexed.any(
      (entry) => entry.$2 == null && puzzle.adjacent(entry.$1, value),
    );
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _placements.clear();
        _reviewing = false;
      case gradeAction:
        _hits += matches;
        _reviewing = true;
      case undoAction:
        _placements.remove(_placements.keys.last);
      case cancelAction:
        _clearDraft();
      case flipAction:
        _flipped = !_flipped;
      default:
        final value = int.parse(action, radix: 36);
        if (value >= 16) {
          _tile = value - 16;
          _flipped = false;
        } else if (first == null) {
          _first = value;
        } else {
          _placements[_tile!] = (
            first: _first!,
            second: value,
            flipped: _flipped,
          );
          _clearDraft();
        }
    }
    return true;
  }

  void _clearDraft() {
    _tile = null;
    _first = null;
    _flipped = false;
  }
}
