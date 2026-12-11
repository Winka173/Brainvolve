import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'block_editor.dart';

export 'block_editor.dart' show BlockCellState;

enum IsometricBuilderTier {
  starter(side: 3, layers: 2, stacks: 4, rounds: 5),
  standard(side: 3, layers: 3, stacks: 5, rounds: 6),
  advanced(side: 4, layers: 3, stacks: 7, rounds: 6);

  const IsometricBuilderTier({
    required this.side,
    required this.layers,
    required this.stacks,
    required this.rounds,
  });

  final int side;
  final int layers;
  final int stacks;
  final int rounds;
}

/// Three orthographic views of a stack height map.
///
/// The top view shows which base cells are occupied. The front view, seen
/// from the bottom edge, shows the tallest stack in each column. The right
/// view shows the tallest stack in each row.
final class BlockViews {
  BlockViews.of(this.side, List<int> heights)
    : top = List.unmodifiable([for (final h in heights) h > 0]),
      front = List.unmodifiable([
        for (var column = 0; column < side; column++)
          [
            for (var row = 0; row < side; row++) heights[row * side + column],
          ].reduce((a, b) => a > b ? a : b),
      ]),
      right = List.unmodifiable([
        for (var row = 0; row < side; row++)
          heights
              .sublist(row * side, (row + 1) * side)
              .reduce((a, b) => a > b ? a : b),
      ]);

  final int side;
  final List<bool> top;
  final List<int> front;
  final List<int> right;

  bool matches(List<int> heights) {
    final other = BlockViews.of(side, heights);
    for (var index = 0; index < top.length; index++) {
      if (other.top[index] != top[index]) return false;
    }
    return other.front.join() == front.join() &&
        other.right.join() == right.join();
  }

  /// Height maps showing these views, stopping once [limit] are found.
  ///
  /// Cells are filled in reading order below the tallest stack their column
  /// and row allow. Each row is checked as soon as it is complete, and the
  /// columns at the end.
  int count({int limit = 2}) {
    final cells = [
      for (var index = 0; index < top.length; index++)
        if (top[index]) index,
    ];
    final heights = List.filled(side * side, 0);
    var found = 0;
    bool rowDone(int row) {
      var tallest = 0;
      for (var column = 0; column < side; column++) {
        final height = heights[row * side + column];
        if (height > tallest) tallest = height;
      }
      return tallest == right[row];
    }

    bool columnsDone() {
      for (var column = 0; column < side; column++) {
        var tallest = 0;
        for (var row = 0; row < side; row++) {
          final height = heights[row * side + column];
          if (height > tallest) tallest = height;
        }
        if (tallest != front[column]) return false;
      }
      return true;
    }

    void place(int next) {
      if (found >= limit) return;
      if (next == cells.length) {
        for (var row = 0; row < side; row++) {
          if (!rowDone(row)) return;
        }
        if (columnsDone()) found++;
        return;
      }
      final cell = cells[next];
      final row = cell ~/ side;
      final finishesRow =
          next + 1 == cells.length || cells[next + 1] ~/ side != row;
      final ceiling = front[cell % side] < right[row]
          ? front[cell % side]
          : right[row];
      for (var height = 1; height <= ceiling; height++) {
        heights[cell] = height;
        if (!finishesRow || rowDone(row)) place(next + 1);
      }
      heights[cell] = 0;
    }

    place(0);
    return found;
  }
}

final class IsometricBuilderPuzzle {
  IsometricBuilderPuzzle(this.side, Iterable<int> target, this.layers)
    : target = List.unmodifiable(target),
      views = BlockViews.of(side, List.of(target));

  final int side;
  final List<int> target;
  final int layers;
  final BlockViews views;
}

final class IsometricBuilderDeck {
  factory IsometricBuilderDeck({
    required int seed,
    required IsometricBuilderTier tier,
  }) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final used = <String>{};
    var fallbacks = 0;
    final puzzles = <IsometricBuilderPuzzle>[];
    for (var round = 0; round < tier.rounds; round++) {
      List<int>? found;
      for (var attempt = 0; attempt < attempts && found == null; attempt++) {
        final heights = _build(random, tier);
        if (used.contains(heights.join())) continue;
        if (BlockViews.of(tier.side, heights).count() == 1) found = heights;
      }
      if (found == null) {
        fallbacks++;
        found = fallback[tier]![round % fallback[tier]!.length];
      }
      used.add(found.join());
      puzzles.add(IsometricBuilderPuzzle(tier.side, found, tier.layers));
    }
    return IsometricBuilderDeck._(tier, List.unmodifiable(puzzles), fallbacks);
  }

  IsometricBuilderDeck._(this.tier, this.puzzles, this.fallbacks);

  IsometricBuilderDeck.practice()
    : tier = IsometricBuilderTier.starter,
      fallbacks = 0,
      puzzles = List.unmodifiable([
        IsometricBuilderPuzzle(2, const [1, 0, 2, 1], 2),
      ]);

  static const gameId = 'SPA15';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  static const attempts = 600;

  /// Uniquely determined models used only if the bounded search finds none.
  static const fallback = {
    IsometricBuilderTier.starter: [
      [0, 0, 2, 1, 0, 2, 0, 0, 2],
      [0, 2, 0, 1, 0, 2, 0, 0, 2],
    ],
    IsometricBuilderTier.standard: [
      [1, 1, 0, 1, 0, 0, 3, 1, 1],
      [1, 0, 0, 3, 3, 2, 0, 2, 0],
    ],
    IsometricBuilderTier.advanced: [
      [0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 3, 2, 1, 1, 0],
      [0, 0, 1, 2, 0, 0, 0, 3, 0, 0, 1, 1, 2, 3, 0, 0],
    ],
  };

  final IsometricBuilderTier tier;
  final List<IsometricBuilderPuzzle> puzzles;

  /// Rounds that used the curated bank because the bounded search failed.
  final int fallbacks;

  static List<int> _build(SeededRandom random, IsometricBuilderTier tier) {
    final cells = List.generate(tier.side * tier.side, (cell) => cell);
    random.shuffle(cells);
    final heights = List.filled(tier.side * tier.side, 0);
    final amount = tier.stacks + random.next(3);
    for (final cell in cells.take(amount)) {
      heights[cell] = 1 + random.next(tier.layers);
    }
    heights[cells.first] = tier.layers;
    return heights;
  }
}

final class IsometricBuilderRun implements RoundRun {
  IsometricBuilderRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const undoAction = BlockEditor.undoAction;
  static const clearAction = BlockEditor.clearAction;
  static const editLimit = 120;
  static String layerAction(int layer) => BlockEditor.layerAction(layer);
  static String cellAction(int index) => BlockEditor.cellAction(index);

  final IsometricBuilderDeck deck;
  late BlockEditor _editor;
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  IsometricBuilderPuzzle get puzzle => deck.puzzles[round];
  List<int> get built => _editor.heights;
  int get layer => _editor.layer;
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;
  BlockCellState cell(int index) => _editor.cell(index);

  /// Views of the current build that disagree with the target.
  ({bool top, bool front, bool right}) get mismatched {
    final mine = BlockViews.of(puzzle.side, built);
    final goal = puzzle.views;
    return (
      top: mine.top.join() != goal.top.join(),
      front: mine.front.join() != goal.front.join(),
      right: mine.right.join() != goal.right.join(),
    );
  }

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && built.join() == puzzle.target.join();
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return true;
    return !exhausted && _editor.canEdit(action);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _reset();
      case checkAction:
        _reviewing = true;
        if (correct) _totalCorrect++;
      default:
        _edits++;
        _editor.edit(action);
    }
    return true;
  }

  void _reset() {
    _editor = BlockEditor(puzzle.side, puzzle.layers);
    _edits = 0;
  }
}
