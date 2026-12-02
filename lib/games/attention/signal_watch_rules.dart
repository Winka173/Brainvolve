import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum SignalWatchTier {
  starter(2, 14, 2, 1900, 2400, 3),
  standard(3, 18, 3, 1550, 1850, 4),
  advanced(3, 24, 3, 1200, 1400, 5);

  const SignalWatchTier(
    this.blocks,
    this.length,
    this.signals,
    this.normalMs,
    this.signalMs,
    this.variants,
  );

  final int blocks;
  final int length;
  final int signals;
  final int normalMs;
  final int signalMs;
  final int variants;
}

enum SignalWatchMode { stepped, timed }

enum SignalMark { doubleBeacon, singleBeacon, twinDots, wave, ring, bar }

typedef SignalCue = ({SignalMark mark, int durationMs});

final class SignalWatchDeck {
  SignalWatchDeck({required int seed, required SignalWatchTier tier})
    : streams = _generate(seed, tier);

  SignalWatchDeck.practice()
    : streams = const [
        [
          (mark: SignalMark.singleBeacon, durationMs: 1900),
          (mark: SignalMark.doubleBeacon, durationMs: 2400),
          (mark: SignalMark.twinDots, durationMs: 1900),
          (mark: SignalMark.wave, durationMs: 1900),
        ],
      ];

  static const gameId = 'ATT11';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  static const minimumGap = 3;

  final List<List<SignalCue>> streams;

  static List<List<SignalCue>> _generate(int seed, SignalWatchTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var block = 0; block < tier.blocks; block++) _stream(random, tier),
    ]);
  }

  static List<SignalCue> _stream(SeededRandom random, SignalWatchTier tier) {
    // Sample from compressed positions, reserving both endpoints and the gaps.
    final reserved = (tier.signals - 1) * (minimumGap - 1);
    final slots = List.generate(
      tier.length - 2 - reserved,
      (index) => index + 1,
    );
    random.shuffle(slots);
    final chosen = slots.take(tier.signals).toList()..sort();
    final placements = {
      for (final (index, start) in chosen.indexed)
        start + (minimumGap - 1) * index,
    };
    final variants = SignalMark.values.skip(1).take(tier.variants).toList();
    final decoys = <SignalMark>[];
    while (decoys.length < tier.length - tier.signals) {
      random.shuffle(variants);
      decoys.addAll(variants);
    }
    var index = 0;
    return List.unmodifiable([
      for (var cue = 0; cue < tier.length; cue++)
        if (placements.contains(cue))
          (
            mark: SignalMark.doubleBeacon,
            durationMs: _jitter(random, tier.signalMs),
          )
        else
          (mark: decoys[index++], durationMs: _jitter(random, tier.normalMs)),
    ]);
  }

  static int _jitter(SeededRandom random, int duration) =>
      duration + 100 * (random.next(5) - 2);
}

enum SignalOutcome { detected, missed, interference, ignored }

final class SignalWatchRun implements RoundRun {
  SignalWatchRun(this.deck, this.mode);

  static const scoreVersion = 1;
  static const showAction = '!';
  static const markAction = '+';
  static const endCueAction = '~';
  static const advanceAction = ChoiceRun.advanceAction;

  final SignalWatchDeck deck;
  final SignalWatchMode mode;
  var _round = 0;
  var _cue = 0;
  var _showing = false;
  var _marked = false;
  var _reviewing = false;
  var _detections = 0;
  var _misses = 0;
  var _falseAlarms = 0;
  final _outcomes = <SignalOutcome>[];
  int activeMs = 0;
  int openedAt = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.streams.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct =>
      reviewing &&
      _outcomes.every(
        (item) =>
            item == SignalOutcome.detected || item == SignalOutcome.ignored,
      );
  @override
  int get points {
    final numerator = 2 * detections;
    final total = numerator + misses + falseAlarms;
    return total == 0 ? 0 : (100 * numerator / total).round();
  }

  bool get showing => _showing && !reviewing;
  bool get marked => _marked;
  bool get timed => mode == SignalWatchMode.timed;
  int get cueIndex => _cue;
  int get detections => _detections;
  int get misses => _misses;
  int get falseAlarms => _falseAlarms;
  List<SignalCue> get stream => deck.streams[round];
  SignalCue get cue => stream[cueIndex];
  List<SignalOutcome> get outcomes => List.unmodifiable(_outcomes);
  int get remainingMs =>
      (openedAt + cue.durationMs - activeMs).clamp(0, cue.durationMs);

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (!showing) return action == showAction;
    return action == endCueAction || (!_marked && action == markAction);
  }

  bool applyAt(String action, int measuredMs) {
    if (measuredMs < activeMs || !canApply(action)) return false;
    if (timed && showing) {
      final expired = measuredMs >= openedAt + cue.durationMs;
      if (expired != (action == endCueAction)) return false;
    }
    activeMs = measuredMs;
    return apply(action);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case showAction:
        _showing = true;
        openedAt = activeMs;
      case advanceAction:
        _round++;
        _cue = 0;
        _reviewing = false;
        _showing = false;
        _outcomes.clear();
      case markAction:
        _marked = true;
      case endCueAction:
        _closeCue();
    }
    return true;
  }

  void _closeCue() {
    final signal = cue.mark == SignalMark.doubleBeacon;
    final outcome = switch ((signal, marked)) {
      (true, true) => SignalOutcome.detected,
      (true, false) => SignalOutcome.missed,
      (false, true) => SignalOutcome.interference,
      (false, false) => SignalOutcome.ignored,
    };
    switch (outcome) {
      case SignalOutcome.detected:
        _detections++;
      case SignalOutcome.missed:
        _misses++;
      case SignalOutcome.interference:
        _falseAlarms++;
      case SignalOutcome.ignored:
        break;
    }
    _outcomes.add(outcome);
    _marked = false;
    if (cueIndex + 1 == stream.length) {
      _reviewing = true;
    } else {
      _cue++;
      openedAt = activeMs;
    }
  }
}
