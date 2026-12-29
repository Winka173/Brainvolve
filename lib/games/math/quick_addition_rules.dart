import '../framework/seeded_random.dart';

enum AdditionTier {
  starter(1, {0: 8, 1: 4}),
  standard(2, {0: 6, 1: 8, 2: 2}),
  advanced(3, {1: 4, 2: 10, 3: 6});

  const AdditionTier(this.digits, this.carryDistribution);

  final int digits;
  final Map<int, int> carryDistribution;

  int get rounds =>
      carryDistribution.values.fold(0, (sum, rounds) => sum + rounds);
}

final class AdditionQuestion {
  const AdditionQuestion(this.first, this.second, {required this.carries});

  final int first;
  final int second;
  final int carries;
  int get answer => first + second;

  @override
  bool operator ==(Object other) =>
      other is AdditionQuestion &&
      other.first == first &&
      other.second == second &&
      other.carries == carries;

  @override
  int get hashCode => Object.hash(first, second, carries);
}

final class AdditionDeck {
  AdditionDeck._(this.seed, this.tier, List<AdditionQuestion> questions)
    : questions = List.unmodifiable(questions);

  static const gameId = 'MAT01';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  factory AdditionDeck.generate({
    required int seed,
    required AdditionTier tier,
  }) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final profiles = <int, List<_CarryPlan>>{};
    for (var bits = 0; bits < (1 << tier.digits); bits++) {
      final mask = [for (var i = 0; i < tier.digits; i++) (bits >> i) & 1];
      final carries = mask.reduce((total, next) => total + next);
      if (tier.carryDistribution.containsKey(carries)) {
        profiles.putIfAbsent(carries, () => []).add(_CarryPlan(carries, mask));
      }
    }
    final counts = [
      for (final entry in tier.carryDistribution.entries)
        for (var round = 0; round < entry.value; round++) entry.key,
    ];
    random.shuffle(counts);
    final used = <(int, int)>{};
    final rounds = <AdditionQuestion>[];
    for (final count in counts) {
      final legalPlans = profiles[count]!;
      final plan = legalPlans[random.next(legalPlans.length)];
      rounds.add(plan.take(random.next(plan.size), used));
    }
    return AdditionDeck._(seed, tier, rounds);
  }

  final int seed;
  final AdditionTier tier;
  final List<AdditionQuestion> questions;
}

final class _CarryPlan {
  _CarryPlan(this.carries, List<int> mask)
    : _columns = [
        for (var column = 0; column < mask.length; column++)
          _digitPairs(
            min: column == mask.length - 1 ? 1 : 0,
            incoming: column == 0 ? 0 : mask[column - 1],
            outgoing: mask[column],
          ),
      ];

  final int carries;
  final List<List<(int, int)>> _columns;
  late final int size = _columns.fold(
    1,
    (product, options) => product * options.length,
  );

  static List<(int, int)> _digitPairs({
    required int min,
    required int incoming,
    required int outgoing,
  }) => [
    for (var left = min; left <= 9; left++)
      for (var right = min; right <= 9; right++)
        if ((left + right + incoming) ~/ 10 == outgoing) (left, right),
  ];

  AdditionQuestion take(int start, Set<(int, int)> used) {
    // At most two ordered ranks represent each previously used unordered sum.
    for (var offset = 0; offset < size; offset++) {
      var rank = (start + offset) % size;
      var first = 0;
      var second = 0;
      var place = 1;
      for (final options in _columns) {
        final (left, right) = options[rank % options.length];
        rank ~/= options.length;
        first += left * place;
        second += right * place;
        place *= 10;
      }
      if (used.add(first <= second ? (first, second) : (second, first))) {
        return AdditionQuestion(first, second, carries: carries);
      }
    }
    throw StateError('Addition profile has no unused expression.');
  }
}

typedef AdditionResult = ({
  AdditionQuestion question,
  int? response,
  bool correct,
});

final class AdditionRun {
  AdditionRun(this.deck);

  static const scoreVersion = 1;
  static final _decimalInteger = RegExp(r'^[0-9]{1,4}$');

  final AdditionDeck deck;
  final _results = <AdditionResult>[];

  int get answered => _results.length;
  AdditionResult? get lastResult => _results.lastOrNull;
  bool get complete => answered == deck.questions.length;
  AdditionQuestion get question => deck.questions[answered];

  /// Whether each answered question was right, oldest first.
  List<bool> get marks => [for (final result in _results) result.correct];
  int get correct => _results.where((result) => result.correct).length;
  int get skipped => _results.where((result) => result.response == null).length;
  int get points => (100 * correct / deck.questions.length).round();

  static int parseAnswer(String text) {
    final value = text.trim();
    if (!_decimalInteger.hasMatch(value)) {
      throw const FormatException('Enter a whole-number answer.');
    }
    return int.parse(value);
  }

  static AdditionResult grade(AdditionQuestion question, int? response) => (
    question: question,
    response: response,
    correct: response == question.answer,
  );

  AdditionResult answer(String text) => record(parseAnswer(text));

  AdditionResult skip() => record(null);

  AdditionResult record(int? response) {
    if (complete) throw StateError('This run is complete.');
    if (response != null) {
      RangeError.checkValueInInterval(response, 0, 9999, 'response');
    }
    final result = grade(question, response);
    _results.add(result);
    return result;
  }
}
