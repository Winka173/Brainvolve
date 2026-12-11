import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'object_orientation_rules.dart' show LandmarkShape;

enum SpatialGridTier {
  starter(size: 3, objects: 3, rounds: 5),
  standard(size: 3, objects: 4, rounds: 6),
  advanced(size: 4, objects: 4, rounds: 6);

  const SpatialGridTier({
    required this.size,
    required this.objects,
    required this.rounds,
  });

  final int size;
  final int objects;
  final int rounds;
}

enum GridClueKind {
  inRow,
  inColumn,
  corner,
  directlyLeft,
  directlyAbove,
  somewhereLeft,
  somewhereAbove,
  sharesSide,
}

/// One statement about object [a], and object [b] for the relations.
final class GridClue {
  const GridClue(this.kind, this.a, [this.b = -1, this.value = -1]);

  final GridClueKind kind;
  final int a;
  final int b;

  /// The row or column number, counted from zero, for line clues.
  final int value;

  bool holds(List<int> cells, int size) {
    final row = cells[a] ~/ size, column = cells[a] % size;
    final otherRow = b < 0 ? 0 : cells[b] ~/ size;
    final otherColumn = b < 0 ? 0 : cells[b] % size;
    return switch (kind) {
      GridClueKind.inRow => row == value,
      GridClueKind.inColumn => column == value,
      GridClueKind.corner =>
        (row == 0 || row == size - 1) && (column == 0 || column == size - 1),
      GridClueKind.directlyLeft => row == otherRow && column + 1 == otherColumn,
      GridClueKind.directlyAbove =>
        column == otherColumn && row + 1 == otherRow,
      GridClueKind.somewhereLeft => column < otherColumn,
      GridClueKind.somewhereAbove => row < otherRow,
      GridClueKind.sharesSide =>
        (row - otherRow).abs() + (column - otherColumn).abs() == 1,
    };
  }

  int get last => b > a ? b : a;
}

final class SpatialGridPuzzle {
  SpatialGridPuzzle(
    this.size,
    Iterable<LandmarkShape> shapes,
    Iterable<int> solution,
    Iterable<GridClue> clues,
  ) : shapes = List.unmodifiable(shapes),
      solution = List.unmodifiable(solution),
      clues = List.unmodifiable(clues);

  final int size;
  final List<LandmarkShape> shapes;
  final List<int> solution;
  final List<GridClue> clues;

  /// Arrangements that satisfy every clue, stopping once [limit] are found.
  static int count(
    int size,
    int objects,
    List<GridClue> clues, {
    int limit = 2,
  }) {
    final cells = List.filled(objects, -1);
    final used = List.filled(size * size, false);
    final checks = [
      for (var index = 0; index < objects; index++)
        [
          for (final clue in clues)
            if (clue.last == index) clue,
        ],
    ];
    var found = 0;
    void place(int index) {
      if (found >= limit) return;
      if (index == objects) {
        found++;
        return;
      }
      for (var cell = 0; cell < size * size; cell++) {
        if (used[cell]) continue;
        cells[index] = cell;
        if (checks[index].every((clue) => clue.holds(cells, size))) {
          used[cell] = true;
          place(index + 1);
          used[cell] = false;
        }
      }
      cells[index] = -1;
    }

    place(0);
    return found;
  }
}

final class SpatialGridDeck {
  factory SpatialGridDeck({required int seed, required SpatialGridTier tier}) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return SpatialGridDeck._(
      tier,
      List.unmodifiable([
        for (var round = 0; round < tier.rounds; round++) _build(random, tier),
      ]),
    );
  }

  SpatialGridDeck._(this.tier, this.puzzles);

  SpatialGridDeck.practice()
    : tier = SpatialGridTier.starter,
      puzzles = List.unmodifiable([
        SpatialGridPuzzle(
          3,
          const [LandmarkShape.star, LandmarkShape.circle],
          const [0, 1],
          const [
            GridClue(GridClueKind.inRow, 0, -1, 0),
            GridClue(GridClueKind.inColumn, 0, -1, 0),
            GridClue(GridClueKind.directlyLeft, 0, 1),
          ],
        ),
      ]);

  static const gameId = 'SPA13';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final SpatialGridTier tier;
  final List<SpatialGridPuzzle> puzzles;

  /// Every clue that is true of [cells].
  static List<GridClue> truths(List<int> cells, int size) {
    final objects = cells.length;
    return [
      for (var a = 0; a < objects; a++) ...[
        GridClue(GridClueKind.inRow, a, -1, cells[a] ~/ size),
        GridClue(GridClueKind.inColumn, a, -1, cells[a] % size),
        GridClue(GridClueKind.corner, a),
        for (var b = 0; b < objects; b++)
          if (a != b)
            for (final kind in [
              GridClueKind.directlyLeft,
              GridClueKind.directlyAbove,
              GridClueKind.somewhereLeft,
              GridClueKind.somewhereAbove,
              if (a < b) GridClueKind.sharesSide,
            ])
              GridClue(kind, a, b),
      ],
    ].where((clue) => clue.holds(cells, size)).toList();
  }

  static SpatialGridPuzzle _build(SeededRandom random, SpatialGridTier tier) {
    final size = tier.size;
    final shapes = [...LandmarkShape.values];
    random.shuffle(shapes);
    final cells = List.generate(size * size, (cell) => cell);
    random.shuffle(cells);
    final solution = cells.take(tier.objects).toList();
    final pool = truths(solution, size);
    random.shuffle(pool);

    // Positional clues are added last so relations carry most puzzles.
    pool.sort((x, y) => _weight(x) - _weight(y));
    final clues = <GridClue>[];
    for (final clue in pool) {
      clues.add(clue);
      if (SpatialGridPuzzle.count(size, tier.objects, clues) == 1) break;
    }
    final order = [...clues];
    random.shuffle(order);
    for (final clue in order) {
      final fewer = [...clues]..remove(clue);
      if (SpatialGridPuzzle.count(size, tier.objects, fewer) == 1) {
        clues.remove(clue);
      }
    }
    return SpatialGridPuzzle(size, shapes.take(tier.objects), solution, clues);
  }

  static int _weight(GridClue clue) => switch (clue.kind) {
    GridClueKind.inRow || GridClueKind.inColumn => 2,
    GridClueKind.corner => 1,
    _ => 0,
  };
}

final class SpatialGridRun implements RoundRun {
  SpatialGridRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const clearAction = 'c';
  static const editLimit = 80;
  static const _cellBase = 0x0B00;
  static String selectAction(int object) => '$object';
  static String cellAction(int cell) => String.fromCharCode(_cellBase + cell);

  final SpatialGridDeck deck;
  final _cells = <int>[];
  var _round = 0;
  var _selected = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  SpatialGridPuzzle get puzzle => deck.puzzles[round];
  List<int> get cells => List.unmodifiable(_cells);
  int get selected => _selected;
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;
  bool get placedAll => !_cells.contains(-1);

  /// The object occupying [cell], if any.
  int? occupant(int cell) {
    final index = _cells.indexOf(cell);
    return index < 0 ? null : index;
  }

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct =>
      reviewing &&
      List.generate(
        _cells.length,
        (i) => _cells[i] == puzzle.solution[i],
      ).every((same) => same);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return placedAll;
    if (exhausted || action.length != 1) return false;
    if (action == clearAction) return _cells.any((cell) => cell >= 0);
    final object = int.tryParse(action);
    if (object != null) return object < _cells.length && object != _selected;
    final cell = action.codeUnitAt(0) - _cellBase;
    return cell >= 0 && cell < puzzle.size * puzzle.size;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _reset();
        return true;
      case checkAction:
        _reviewing = true;
        if (correct) _totalCorrect++;
        return true;
    }
    _edits++;
    if (action == clearAction) {
      _cells.fillRange(0, _cells.length, -1);
      _selected = 0;
      return true;
    }
    final object = int.tryParse(action);
    if (object != null) {
      _selected = object;
      return true;
    }
    final cell = action.codeUnitAt(0) - _cellBase;
    final there = occupant(cell);
    if (there == _selected) {
      _cells[_selected] = -1;
    } else {
      if (there != null) _cells[there] = -1;
      _cells[_selected] = cell;
      final next = _cells.indexOf(-1);
      if (next >= 0) _selected = next;
    }
    return true;
  }

  void _reset() {
    _cells
      ..clear()
      ..addAll(List.filled(puzzle.shapes.length, -1));
    _selected = 0;
    _edits = 0;
  }
}
