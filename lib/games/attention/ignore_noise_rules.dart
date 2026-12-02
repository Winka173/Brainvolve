import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum IgnoreNoiseTier {
  starter(2, 2, 4400, 0.54),
  standard(3, 3, 3600, 0.78),
  advanced(2, 4, 3000, 1);

  const IgnoreNoiseTier(
    this.repetitions,
    this.flankersPerSide,
    this.windowMs,
    this.flankerWeight,
  );

  final int repetitions;
  final int flankersPerSide;
  final int windowMs;
  final double flankerWeight;

  Iterable<NoiseDirection> get directions => switch (this) {
    IgnoreNoiseTier.advanced => NoiseDirection.values,
    _ => const [NoiseDirection.left, NoiseDirection.right],
  };

  int get rounds => repetitions * directions.length * 2;
}

enum NoiseDirection {
  left('L'),
  up('U'),
  right('R'),
  down('D');

  const NoiseDirection(this.action);
  final String action;

  NoiseDirection get opposite => values[(index + 2) % values.length];
}

enum IgnoreNoiseMode { untimed, timed }

final class NoiseCue {
  const NoiseCue(this.tier, this.target, this.aligned);

  final IgnoreNoiseTier tier;
  final NoiseDirection target;
  final bool aligned;

  NoiseDirection get flank => aligned ? target : target.opposite;

  Iterable<NoiseDirection> get arrows sync* {
    for (var i = 0; i < tier.flankersPerSide; i++) {
      yield flank;
    }
    yield target;
    for (var i = 0; i < tier.flankersPerSide; i++) {
      yield flank;
    }
  }
}

final class IgnoreNoiseDeck {
  IgnoreNoiseDeck({required int seed, required IgnoreNoiseTier tier})
    : cues = _generate(seed, tier);

  IgnoreNoiseDeck.practice()
    : cues = const [
        NoiseCue(IgnoreNoiseTier.starter, NoiseDirection.left, true),
        NoiseCue(IgnoreNoiseTier.starter, NoiseDirection.right, false),
      ];

  static const gameId = 'ATT09';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<NoiseCue> cues;

  static List<NoiseCue> _generate(int seed, IgnoreNoiseTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final cues = [
      for (var repeat = 0; repeat < tier.repetitions; repeat++)
        for (final target in tier.directions) ...[
          NoiseCue(tier, target, true),
          NoiseCue(tier, target, false),
        ],
    ];
    random.shuffle(cues);
    return List.unmodifiable(cues);
  }
}

final class IgnoreNoiseRun implements RoundRun {
  IgnoreNoiseRun(this.deck, this.mode);

  static const scoreVersion = 1;
  static const showAction = '!';
  static const timeoutAction = '~';
  static const advanceAction = ChoiceRun.advanceAction;

  final IgnoreNoiseDeck deck;
  final IgnoreNoiseMode mode;
  var _round = 0;
  var _alignedHits = 0;
  var _opposedHits = 0;
  var _timeouts = 0;
  var _showing = false;
  String? _response;
  int activeMs = 0;
  int shownAt = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.cues.length;
  @override
  bool get reviewing => _response != null;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && _response == cue.target.action;
  @override
  int get points => (100 * (alignedHits + opposedHits) / roundCount).round();

  NoiseCue get cue => deck.cues[round];
  NoiseDirection? get selected => cue.tier.directions
      .where((direction) => direction.action == _response)
      .firstOrNull;
  bool get showing => _showing && !reviewing;
  bool get timed => mode == IgnoreNoiseMode.timed;
  bool get timedOut => _response == timeoutAction;
  int get alignedHits => _alignedHits;
  int get opposedHits => _opposedHits;
  int get timeouts => _timeouts;
  int get remainingMs =>
      (shownAt + cue.tier.windowMs - activeMs).clamp(0, cue.tier.windowMs);

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (!showing) return action == showAction;
    if (action == timeoutAction) return timed;
    return cue.tier.directions.any((direction) => direction.action == action);
  }

  bool applyAt(String action, int measuredMs) {
    if (measuredMs < activeMs || !canApply(action)) return false;
    if (timed && showing) {
      final expired = measuredMs >= shownAt + cue.tier.windowMs;
      if (expired != (action == timeoutAction)) return false;
    }
    activeMs = measuredMs;
    return apply(action);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case showAction:
        shownAt = activeMs;
        _showing = true;
      case advanceAction:
        _round++;
        _showing = false;
        _response = null;
      case timeoutAction:
        _response = action;
        _timeouts++;
      default:
        _response = action;
        if (correct) {
          if (cue.aligned) {
            _alignedHits++;
          } else {
            _opposedHits++;
          }
        }
    }
    return true;
  }
}
