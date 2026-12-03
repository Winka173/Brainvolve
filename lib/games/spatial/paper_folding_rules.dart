import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum PaperFoldDirection { left, right, up, down }

enum PaperFoldingTier {
  starter(5, 4, 1, 1),
  standard(6, 6, 2, 1),
  advanced(8, 8, 3, 2);

  const PaperFoldingTier(this.rounds, this.size, this.folds, this.punches);
  final int rounds;
  final int size;
  final int folds;
  final int punches;
}

typedef PaperCell = (int, int);

final class SheetBounds {
  const SheetBounds(this.top, this.left, this.bottom, this.right);
  const SheetBounds.square(int size) : this(0, 0, size, size);

  final int top;
  final int left;
  final int bottom;
  final int right;
  int get rows => bottom - top;
  int get columns => right - left;

  bool contains(PaperCell point) =>
      point.$1 >= top &&
      point.$1 < bottom &&
      point.$2 >= left &&
      point.$2 < right;

  Iterable<PaperCell> get cells sync* {
    for (var row = top; row < bottom; row++) {
      for (var column = left; column < right; column++) {
        yield (row, column);
      }
    }
  }
}

final class PaperFold {
  const PaperFold(this.before, this.direction);

  final SheetBounds before;
  final PaperFoldDirection direction;
  bool get vertical =>
      direction == PaperFoldDirection.left ||
      direction == PaperFoldDirection.right;
  int get crease => vertical
      ? before.left + before.columns ~/ 2
      : before.top + before.rows ~/ 2;

  SheetBounds get after => switch (direction) {
    PaperFoldDirection.left => SheetBounds(
      before.top,
      before.left,
      before.bottom,
      crease,
    ),
    PaperFoldDirection.right => SheetBounds(
      before.top,
      crease,
      before.bottom,
      before.right,
    ),
    PaperFoldDirection.up => SheetBounds(
      before.top,
      before.left,
      crease,
      before.right,
    ),
    PaperFoldDirection.down => SheetBounds(
      crease,
      before.left,
      before.bottom,
      before.right,
    ),
  };

  PaperCell opposite(PaperCell cell) => vertical
      ? (cell.$1, 2 * crease - 1 - cell.$2)
      : (2 * crease - 1 - cell.$1, cell.$2);
}

final class PaperFoldingPuzzle {
  PaperFoldingPuzzle(
    this.size,
    Iterable<PaperFold> folds,
    Iterable<PaperCell> punches,
  ) : folds = List.unmodifiable(folds),
      punches = Set.unmodifiable(punches);

  final int size;
  final List<PaperFold> folds;
  final Set<PaperCell> punches;

  SheetBounds get folded => folds.last.after;

  late final Set<PaperCell> solution = Set.unmodifiable(_unfold());

  Set<PaperCell> _unfold() {
    var holes = punches;
    for (final fold in folds.reversed) {
      holes = {...holes, for (final hole in holes) fold.opposite(hole)};
    }
    return holes;
  }
}

final class PaperFoldingDeck {
  PaperFoldingDeck({required int seed, required PaperFoldingTier tier})
    : puzzles = _generate(seed, tier);

  PaperFoldingDeck.practice()
    : puzzles = List.unmodifiable([
        PaperFoldingPuzzle(
          4,
          const [PaperFold(SheetBounds.square(4), PaperFoldDirection.right)],
          const [(1, 3)],
        ),
      ]);

  static const gameId = 'SPA04';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<PaperFoldingPuzzle> puzzles;

  static List<PaperFoldingPuzzle> _generate(int seed, PaperFoldingTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var index = 0; index < tier.rounds; index++)
        _puzzle(tier, random, index),
    ]);
  }

  static PaperFoldingPuzzle _puzzle(
    PaperFoldingTier tier,
    SeededRandom random,
    int index,
  ) {
    var sheet = SheetBounds.square(tier.size);
    final folds = <PaperFold>[];
    for (var step = 0; step < tier.folds; step++) {
      final horizontal = sheet.columns > 1 && sheet.columns.isEven;
      final vertical = sheet.rows > 1 && sheet.rows.isEven;
      final chooseHorizontal = step == 0
          ? index.isEven
          : horizontal && (!vertical || random.next(2) == 0);
      final towardEnd = random.next(2) == 0;
      final direction = switch ((chooseHorizontal, towardEnd)) {
        (true, false) => PaperFoldDirection.left,
        (true, true) => PaperFoldDirection.right,
        (false, false) => PaperFoldDirection.up,
        (false, true) => PaperFoldDirection.down,
      };
      final fold = PaperFold(sheet, direction);
      folds.add(fold);
      sheet = fold.after;
    }
    final cells = sheet.cells.toList();
    random.shuffle(cells);
    return PaperFoldingPuzzle(tier.size, folds, cells.take(tier.punches));
  }
}

final class PaperFoldingRun implements RoundRun {
  PaperFoldingRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const foldAction = '>';
  static const previousFoldAction = '<';
  static const checkAction = '+';
  static const _markBase = 0x0400;
  static String markAction(PaperCell cell, int size) =>
      String.fromCharCode(_markBase + cell.$1 * size + cell.$2);

  final PaperFoldingDeck deck;
  final _marked = <PaperCell>{};
  var _round = 0;
  var _step = 0;
  var _found = 0;
  var _misses = 0;
  var _extras = 0;
  var _reviewing = false;

  PaperFoldingPuzzle get puzzle => deck.puzzles[round];
  int get step => _step;
  bool get punching => step == puzzle.folds.length;
  bool get answering => step > puzzle.folds.length;
  Set<PaperCell> get marked => Set.unmodifiable(_marked);
  int get found => _found;
  int get misses => _misses;
  int get extras => _extras;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct =>
      reviewing &&
      marked.length == puzzle.solution.length &&
      marked.containsAll(puzzle.solution);
  @override
  int get points => found + misses + extras == 0
      ? 0
      : (100 * found / (found + misses + extras)).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == foldAction) return !answering;
    if (action == previousFoldAction) return step > 0;
    if (!answering) return false;
    if (action == checkAction) return true;
    if (action.length != 1) return false;
    final cell = action.codeUnitAt(0) - _markBase;
    return cell >= 0 && cell < puzzle.size * puzzle.size;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _step = 0;
        _marked.clear();
        _reviewing = false;
      case foldAction:
        _step++;
      case previousFoldAction:
        _step--;
      case checkAction:
        final foundHere = _marked.intersection(puzzle.solution).length;
        _found += foundHere;
        _misses += puzzle.solution.length - foundHere;
        _extras += _marked.length - foundHere;
        _reviewing = true;
      default:
        final offset = action.codeUnitAt(0) - _markBase;
        final cell = (offset ~/ puzzle.size, offset % puzzle.size);
        if (!_marked.remove(cell)) _marked.add(cell);
    }
    return true;
  }
}
