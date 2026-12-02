import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum NumberRecallTier {
  starter(5, 4, 6, 4600),
  standard(6, 6, 8, 4200),
  advanced(7, 8, 11, 3800);

  const NumberRecallTier(
    this.rounds,
    this.shortest,
    this.longest,
    this.exposureMs,
  );

  final int rounds;
  final int shortest;
  final int longest;
  final int exposureMs;
}

final class NumberRecallDeck {
  NumberRecallDeck({required int seed, required NumberRecallTier tier})
    : exposure = Duration(milliseconds: tier.exposureMs),
      strings = _generate(seed, tier);

  const NumberRecallDeck.practice()
    : exposure = const Duration(seconds: 6),
      strings = const ['0472'];

  static const gameId = 'MEM05';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final Duration exposure;
  final List<String> strings;

  static List<String> _generate(int seed, NumberRecallTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final leadingZeroRound = random.next(tier.rounds);
    final output = <String>{};
    for (var round = 0; round < tier.rounds; round++) {
      final length =
          tier.shortest + random.next(tier.longest - tier.shortest + 1);
      final first = round == leadingZeroRound ? 0 : random.next(10);
      final inner = List.generate(length - 2, (_) => random.next(10)).join();
      final base = '$first$inner';
      var last = random.next(10);
      while (!output.add('$base$last')) {
        last = (last + 1) % 10;
      }
    }
    return List.unmodifiable(output);
  }

  static List<String> groups(String digits) {
    final length = digits.length;
    final count = length <= 6 ? 2 : 3;
    return [
      for (var at = 0; at < count; at++)
        digits.substring(at * length ~/ count, (at + 1) * length ~/ count),
    ];
  }
}

enum NumberRecallPhase { study, entry, review }

final class NumberRecallRun implements RoundRun {
  NumberRecallRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const hideAction = 'h';
  static final _digitString = RegExp(r'^[0-9]+$');

  final NumberRecallDeck deck;
  var _phase = NumberRecallPhase.study;
  var _round = 0;
  var _hits = 0;
  var _perfect = 0;
  String? _answer;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.strings.length;
  @override
  bool get reviewing => phase == NumberRecallPhase.review;
  @override
  bool get correct => reviewing && digits == answer;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * hits / opportunities).round();

  NumberRecallPhase get phase => _phase;
  String get digits => deck.strings[round];
  String? get answer => _answer;
  int get hits => _hits;
  int get perfect => _perfect;
  int get opportunities =>
      deck.strings.fold(0, (sum, digits) => sum + digits.length);

  int get currentHits {
    final current = answer;
    if (current == null) return 0;
    var total = 0;
    for (var index = 0; index < digits.length; index++) {
      if (current[index] == digits[index]) total++;
    }
    return total;
  }

  @override
  bool canApply(String action) => switch (phase) {
    NumberRecallPhase.study => action == hideAction,
    NumberRecallPhase.entry =>
      action.length == digits.length && _digitString.hasMatch(action),
    NumberRecallPhase.review => action == advanceAction && !complete,
  };

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (phase) {
      case NumberRecallPhase.study:
        _phase = NumberRecallPhase.entry;
      case NumberRecallPhase.entry:
        _answer = action;
        _phase = NumberRecallPhase.review;
        _hits += currentHits;
        if (correct) _perfect++;
      case NumberRecallPhase.review:
        _round++;
        _answer = null;
        _phase = NumberRecallPhase.study;
    }
    return true;
  }
}
