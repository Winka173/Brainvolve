import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum BalanceLogicTier {
  starter(5, 2, 6, 3),
  standard(6, 3, 8, 4),
  advanced(8, 4, 9, 5);

  const BalanceLogicTier(
    this.rounds,
    this.symbols,
    this.maxWeight,
    this.options,
  );

  final int rounds;
  final int symbols;
  final int maxWeight;
  final int options;
}

final class BalanceEquation {
  const BalanceEquation(this.coefficients, this.units);

  final List<int> coefficients;
  final int units;

  int difference(List<int> weights) => coefficients.indexed.fold(
    0,
    (sum, entry) => sum + entry.$2 * weights[entry.$1],
  );
}

final class BalancePuzzle implements ChoiceQuestion {
  const BalancePuzzle._(
    this.weights,
    this.equations,
    this.target,
    this.options,
  );

  final List<int> weights;
  final List<BalanceEquation> equations;
  final int target;
  final List<int> options;

  @override
  int get optionCount => options.length;
  @override
  int get answerIndex => options.indexOf(weights[target]);
}

final class BalanceLogicDeck {
  BalanceLogicDeck({required int seed, required BalanceLogicTier tier})
    : puzzles = _generate(seed, tier);

  const BalanceLogicDeck.practice()
    : puzzles = const [
        BalancePuzzle._(
          [3, 5],
          [
            BalanceEquation([1, 0], 3),
            BalanceEquation([1, -1], -2),
          ],
          1,
          [4, 5, 6],
        ),
      ];

  static const gameId = 'LOG09';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<BalancePuzzle> puzzles;

  static final _vectors = {
    for (final tier in BalanceLogicTier.values) tier: _allVectors(tier),
  };

  static List<List<int>> _allVectors(BalanceLogicTier tier) {
    final result = <List<int>>[];
    void extend(List<int> row) {
      if (row.length == tier.symbols) {
        final nonzero = row.where((factor) => factor != 0).toList();
        if (nonzero.isEmpty || nonzero.first < 0) return;
        if (tier != BalanceLogicTier.starter &&
            (nonzero.length < 2 || !nonzero.any((value) => value < 0))) {
          return;
        }
        if (nonzero.fold(0, (sum, coefficient) => sum + coefficient.abs()) >
            6) {
          return;
        }
        result.add(List.unmodifiable(row));
        return;
      }
      for (var value = -2; value <= 2; value++) {
        extend([...row, value]);
      }
    }

    extend(const []);
    return List.unmodifiable(result);
  }

  static List<BalancePuzzle> _generate(int seed, BalanceLogicTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List<BalancePuzzle>.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _puzzle(random, tier),
    ]);
  }

  static BalancePuzzle _puzzle(SeededRandom random, BalanceLogicTier tier) {
    final weights = List.generate(tier.maxWeight - 1, (index) => index + 2);
    random.shuffle(weights);
    final selected = weights.take(tier.symbols).toList();
    final shuffled = [..._vectors[tier]!];
    random.shuffle(shuffled);
    final candidates = tier == BalanceLogicTier.starter
        ? shuffled
        : [
            for (var active = tier.symbols; active >= 2; active--)
              ...shuffled.where(
                (row) => row.where((value) => value != 0).length == active,
              ),
          ];
    final anchor = tier == BalanceLogicTier.starter
        ? List<int>.unmodifiable(random.next(2) == 0 ? [0, 1] : [1, 0])
        : null;
    final rows = <List<int>>[?anchor];
    final equations = <BalanceEquation>[
      if (anchor != null) BalanceEquation(anchor, selected[anchor.indexOf(1)]),
    ];
    for (final candidate in candidates) {
      final units = candidate.indexed.fold(
        0,
        (sum, entry) => sum + entry.$2 * selected[entry.$1],
      );
      if (units.abs() > 11 || !_independent([...rows, candidate])) continue;
      rows.add(candidate);
      equations.add(BalanceEquation(candidate, units));
      if (equations.length == tier.symbols) break;
    }
    if (equations.length != tier.symbols) {
      throw StateError('The generated balance system is underdetermined.');
    }
    random.shuffle(equations);
    final target = random.next(tier.symbols);
    final answer = selected[target];
    final distractors = [
      for (var weight = 1; weight <= tier.maxWeight; weight++)
        if (weight != answer) weight,
    ];
    distractors.sort((a, b) {
      final distance = (a - answer).abs().compareTo((b - answer).abs());
      return distance == 0 ? a.compareTo(b) : distance;
    });
    final options = [answer, ...distractors.take(tier.options - 1)];
    random.shuffle(options);
    return BalancePuzzle._(
      List.unmodifiable(selected),
      List.unmodifiable(equations),
      target,
      List.unmodifiable(options),
    );
  }

  static bool _independent(List<List<int>> rows) {
    final gram = [
      for (final first in rows)
        [
          for (final second in rows)
            first.indexed.fold(
              0,
              (sum, entry) => sum + entry.$2 * second[entry.$1],
            ),
        ],
    ];
    return _determinant(gram) != 0;
  }

  static int _determinant(List<List<int>> matrix) {
    if (matrix.length == 1) return matrix.first.first;
    var determinant = 0;
    for (var col = 0; col < matrix.length; col++) {
      final factor = matrix[0][col];
      if (factor == 0) continue;
      final minor = [
        for (final row in matrix.skip(1))
          [
            for (final (index, value) in row.indexed)
              if (index != col) value,
          ],
      ];
      determinant += (col.isEven ? factor : -factor) * _determinant(minor);
    }
    return determinant;
  }
}

final class BalanceLogicRun extends ChoiceRun<BalancePuzzle> {
  BalanceLogicRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  final BalanceLogicDeck deck;
}
