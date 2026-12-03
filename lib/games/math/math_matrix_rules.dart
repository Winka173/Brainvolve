import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum MathMatrixTier {
  starter(4, 3, 3),
  standard(5, 4, 6),
  advanced(6, 5, 10);

  const MathMatrixTier(this.rounds, this.size, this.holes);
  final int rounds;
  final int size;
  final int holes;
  bool get diagonals => this == advanced;
}

final class MathMatrixPanel {
  MathMatrixPanel(this.tier, Iterable<int> solution, Iterable<int> holes)
    : solution = List.unmodifiable(solution),
      holes = Set.unmodifiable(holes);

  final MathMatrixTier tier;
  final List<int> solution;
  final Set<int> holes;
  int get size => tier.size;

  int rowTotal(int row) =>
      sum([for (var column = 0; column < size; column++) row * size + column]);
  int columnTotal(int column) =>
      sum([for (var row = 0; row < size; row++) row * size + column]);
  int diagonalTotal({required bool falling}) => sum([
    for (var row = 0; row < size; row++)
      row * size + (falling ? row : size - 1 - row),
  ]);

  int sum(Iterable<int> indices) =>
      indices.fold(0, (total, index) => total + solution[index]);
}

final class MathMatrixDeck {
  MathMatrixDeck({required int seed, required MathMatrixTier tier})
    : panels = _generate(seed, tier);

  MathMatrixDeck.practice()
    : panels = List.unmodifiable([
        MathMatrixPanel(
          MathMatrixTier.starter,
          [3, 6, 2, 5, 1, 7, 4, 8, 9],
          {0, 1, 4},
        ),
      ]);

  static const gameId = 'MAT17';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<MathMatrixPanel> panels;

  static List<MathMatrixPanel> _generate(int seed, MathMatrixTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _panel(random, tier),
    ]);
  }

  static MathMatrixPanel _panel(SeededRandom random, MathMatrixTier tier) {
    final width = tier.size;
    final count = width * width;
    final values = List.generate(
      count,
      (_) => switch (tier) {
        MathMatrixTier.starter => 1 + random.next(12),
        MathMatrixTier.standard => 1 + random.next(38),
        MathMatrixTier.advanced => random.next(53) - 24,
      },
    );
    final vectors = [
      for (var cell = 0; cell < count; cell++)
        _coefficient(width, cell ~/ width, cell % width, tier.diagonals),
    ];
    final indices = List.generate(count, (index) => index);
    random.shuffle(indices);
    final axes = List.generate(width, (index) => index);
    random.shuffle(axes);
    final a = axes[0];
    final b = axes[1];
    final holes = {a * width + a, a * width + b, b * width + b};
    if (tier.diagonals) {
      // This rectangle has a free cycle with row and column clues alone.
      // The main diagonal equation removes that degree of freedom.
      holes.add(b * width + a);
    }

    for (final cell in indices) {
      if (holes.length == tier.holes) break;
      if (holes.contains(cell)) continue;
      if (_independent([...holes, cell].map((index) => vectors[index]))) {
        holes.add(cell);
      }
    }
    return MathMatrixPanel(tier, values, holes.toList()..sort());
  }

  static List<int> _coefficient(
    int size,
    int row,
    int column,
    bool diagonals,
  ) => [
    for (var index = 0; index < size; index++) index == row ? 1 : 0,
    for (var index = 0; index < size; index++) index == column ? 1 : 0,
    if (diagonals) ...[
      if (row == column) 1 else 0,
      if (row + column == size - 1) 1 else 0,
    ],
  ];

  static bool _independent(Iterable<List<int>> vectors) {
    // A full rank over a prime field also proves full rank over the rationals.
    const prime = 101;
    final rows = vectors.map((row) => row.toList()).toList();
    var rank = 0;
    for (var column = 0; column < rows.first.length; column++) {
      final selected = rows.indexWhere((row) => row[column] != 0, rank);
      if (selected < 0) continue;
      final pivot = rows[selected];
      rows[selected] = rows[rank];
      rows[rank] = pivot;
      for (var index = rank + 1; index < rows.length; index++) {
        final candidate = rows[index];
        final factor = candidate[column];
        if (factor == 0) continue;
        for (var entry = column; entry < candidate.length; entry++) {
          candidate[entry] =
              (pivot[column] * candidate[entry] - factor * pivot[entry]) %
              prime;
        }
      }
      rank++;
      if (rank == rows.length) return true;
    }
    return false;
  }
}

final class MathMatrixRun implements RoundRun {
  MathMatrixRun(this.deck) {
    _active = panel.holes.first;
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const signAction = '~';
  static const eraseAction = '!';
  static const clearAction = '?';
  static const _letters = 'abcdefghijklmnopqrstuvwxy';
  static String cellAction(int cell) => _letters[cell];

  final MathMatrixDeck deck;
  final _drafts = <int, String>{};
  late int _active;
  var _round = 0;
  var _wins = 0;
  var _rightCells = 0;
  var _scoredCells = 0;
  var _reviewing = false;

  MathMatrixPanel get panel => deck.panels[round];
  int get active => _active;
  String get draft => _drafts[active] ?? '';
  int? entered(int cell) => int.tryParse(_drafts[cell] ?? '');
  int get filled => panel.holes.where((cell) => entered(cell) != null).length;
  int get wins => _wins;
  int get rightCells => _rightCells;
  int get scoredCells => _scoredCells;

  int get _digits => draft.startsWith('-') ? draft.length - 1 : draft.length;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.panels.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct =>
      reviewing &&
      panel.holes.every((cell) => entered(cell) == panel.solution[cell]);
  @override
  int get points => (100 * wins / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return filled == panel.holes.length;
    if (action == signAction) return panel.tier.diagonals;
    if (action == eraseAction || action == clearAction) return draft.isNotEmpty;
    if (action.length != 1) return false;
    final cell = _letters.indexOf(action);
    if (cell >= 0) return cell != active && panel.holes.contains(cell);
    return _digits < 2 && int.tryParse(action) != null;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _drafts.clear();
        _active = panel.holes.first;
        _reviewing = false;
      case checkAction:
        _reviewing = true;
        _scoredCells += panel.holes.length;
        _rightCells += panel.holes
            .where((cell) => entered(cell) == panel.solution[cell])
            .length;
        if (correct) _wins++;
      case signAction:
        _drafts[active] = draft.startsWith('-')
            ? draft.substring(1)
            : '-$draft';
      case eraseAction:
        _drafts[active] = draft.substring(0, draft.length - 1);
      case clearAction:
        _drafts.remove(active);
      default:
        final cell = _letters.indexOf(action);
        if (cell >= 0) {
          _active = cell;
        } else {
          _drafts[active] = '$draft$action';
        }
    }
    return true;
  }
}
