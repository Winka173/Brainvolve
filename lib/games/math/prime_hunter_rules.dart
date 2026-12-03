import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum PrimeHunterTier {
  starter(5, 8, 39, 3, 2, 4),
  standard(6, 12, 97, 4, 3, 5),
  advanced(8, 16, 241, 4, 4, 6);

  const PrimeHunterTier(
    this.rounds,
    this.cards,
    this.ceiling,
    this.fewestPrimes,
    this.densityChoices,
    this.factorChoices,
  );
  final int rounds;
  final int cards;
  final int ceiling;
  final int fewestPrimes;
  final int densityChoices;
  final int factorChoices;
}

/// Returns the least divisor above one, or null for a prime or a value below two.
int? primeHunterFactor(int value) {
  if (value < 4) return null;
  if (value.isEven) return 2;
  for (var divisor = 3; divisor * divisor <= value; divisor += 2) {
    if (value % divisor == 0) return divisor;
  }
  return null;
}

bool primeHunterPrime(int value) =>
    value >= 2 && primeHunterFactor(value) == null;

final class PrimeHunterPanel {
  PrimeHunterPanel(Iterable<int> values, this.composite, Iterable<int> factors)
    : values = List.unmodifiable(values),
      factors = List.unmodifiable(factors);

  final List<int> values;
  final int composite;
  final List<int> factors;

  Set<int> get primes => {
    for (final (index, value) in values.indexed)
      if (primeHunterPrime(value)) index,
  };
  bool proves(int value) =>
      value > 1 && value < composite && composite % value == 0;
}

final class PrimeHunterDeck {
  PrimeHunterDeck({required int seed, required PrimeHunterTier tier})
    : panels = _generate(seed, tier);

  PrimeHunterDeck.practice()
    : panels = List.unmodifiable([
        PrimeHunterPanel([1, 2, 9, 17, 21, 23, 25, 33], 21, [2, 3, 5, 7]),
      ]);

  static const gameId = 'MAT16';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<PrimeHunterPanel> panels;

  static List<PrimeHunterPanel> _generate(int seed, PrimeHunterTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final range = [for (var value = 2; value <= tier.ceiling; value++) value];
    final primes = range.where(primeHunterPrime).toList();
    final composites = range
        .where((value) => !primeHunterPrime(value))
        .toList();
    final witnesses = composites
        .where(
          (value) => switch (tier) {
            PrimeHunterTier.starter => value >= 15,
            PrimeHunterTier.standard => value >= 35 && value.isOdd,
            PrimeHunterTier.advanced =>
              value >= 49 && primeHunterFactor(value)! >= 5,
          },
        )
        .toList();
    random.shuffle(witnesses);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _panel(random, tier, primes, composites, witnesses[round], round),
    ]);
  }

  static PrimeHunterPanel _panel(
    SeededRandom random,
    PrimeHunterTier tier,
    List<int> primePool,
    List<int> compositePool,
    int witness,
    int round,
  ) {
    final primeCount = tier.fewestPrimes + random.next(tier.densityChoices);
    final primes = [...primePool];
    random.shuffle(primes);
    final composites = compositePool
        .where((value) => value != witness)
        .toList();
    random.shuffle(composites);
    final values = [
      ...primes.take(primeCount),
      witness,
      if (tier == PrimeHunterTier.starter && round == 0) 1,
    ];
    values.addAll(composites.take(tier.cards - values.length));
    random.shuffle(values);

    final factor = primeHunterFactor(witness)!;
    final other = witness ~/ factor;
    final candidates = [factor, if (factor != other) other];
    final decoys = [
      for (
        var candidate = 2;
        candidate < witness && candidate <= other + 3;
        candidate++
      )
        if (witness % candidate != 0) candidate,
    ];
    random.shuffle(decoys);
    candidates.addAll(decoys.take(tier.factorChoices - candidates.length));
    random.shuffle(candidates);
    return PrimeHunterPanel(values, witness, candidates);
  }
}

final class PrimeHunterRun implements RoundRun {
  PrimeHunterRun(this.deck);

  static const scoreVersion = 1;
  static const checkAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;
  static const _cards = 'abcdefghijklmnop';
  static const _factors = 'QRSTUV';
  static String cardAction(int index) => _cards[index];
  static String factorAction(int index) => _factors[index];

  final PrimeHunterDeck deck;
  final _marked = <int>{};
  var _round = 0;
  var _reviewing = false;
  int? _factor;
  var _found = 0;
  var _misses = 0;
  var _extra = 0;
  var _proofs = 0;
  var _graded = 0;

  PrimeHunterPanel get panel => deck.panels[round];
  Set<int> get marked => Set.unmodifiable(_marked);
  int? get factor => _factor;
  int get found => _found;
  int get misses => _misses;
  int get extra => _extra;
  int get proofs => _proofs;
  bool get proved => _factor != null && panel.proves(panel.factors[_factor!]);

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
      proved &&
      _marked.length == panel.primes.length &&
      _marked.containsAll(panel.primes);
  @override
  int get points => _graded == 0
      ? 0
      : (100 * (found + proofs) / (found + misses + extra + _graded)).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return true;
    if (action.length != 1) return false;
    final card = _cards.indexOf(action);
    final proof = _factors.indexOf(action);
    return (card >= 0 && card < panel.values.length) ||
        (proof >= 0 && proof < panel.factors.length);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _marked.clear();
        _factor = null;
      case checkAction:
        _reviewing = true;
        final correctMarks = _marked.intersection(panel.primes).length;
        _found += correctMarks;
        _misses += panel.primes.length - correctMarks;
        _extra += _marked.length - correctMarks;
        if (proved) _proofs++;
        _graded++;
      default:
        final card = _cards.indexOf(action);
        if (card >= 0) {
          if (!_marked.remove(card)) _marked.add(card);
        } else {
          final proof = _factors.indexOf(action);
          _factor = proof == _factor ? null : proof;
        }
    }
    return true;
  }
}
