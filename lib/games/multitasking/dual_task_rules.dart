import '../framework/seeded_random.dart';

enum DualChannel {
  spatial,
  number;

  DualChannel get other => this == spatial ? number : spatial;
}

enum DualTier {
  starter(8, 5200, 850),
  standard(10, 4100, 620),
  advanced(12, 3200, 400);

  const DualTier(this.rounds, this.windowMs, this.staggerMs);

  final int rounds;
  final int windowMs;
  final int staggerMs;
}

typedef DualCue = ({
  int target,
  int signal,
  int number,
  DualChannel lead,
  int leadMs,
});

final class DualAttempt {
  const DualAttempt(this.choice, {this.latencyMs});

  final int? choice;
  final int? latencyMs;

  @override
  bool operator ==(Object other) =>
      other is DualAttempt &&
      other.choice == choice &&
      other.latencyMs == latencyMs;

  @override
  int get hashCode => Object.hash(choice, latencyMs);
}

typedef DualResult = ({DualAttempt spatial, DualAttempt number});
typedef DualGrade = ({bool spatial, bool number});
typedef DualStats = ({int correct, int missed, int? medianMs});

final class DualTrial {
  DualTrial(this.cue, this.tier, {required this.timed});

  final DualCue cue;
  final DualTier tier;
  final bool timed;
  final _shownAt = <DualChannel, int>{};
  final _attempts = <DualChannel, DualAttempt>{};
  bool _interrupted = false;

  bool isPresented(DualChannel channel) => _shownAt.containsKey(channel);
  DualAttempt? attempt(DualChannel channel) => _attempts[channel];

  int? deadline(DualChannel channel) {
    final start = _shownAt[channel];
    if (!timed || start == null || _attempts.containsKey(channel)) return null;
    return start + tier.windowMs;
  }

  DualResult? get result => _attempts.length == 2
      ? (
          spatial: _attempts[DualChannel.spatial]!,
          number: _attempts[DualChannel.number]!,
        )
      : null;

  void present(DualChannel channel, int elapsedMs) {
    if (elapsedMs < 0) throw RangeError.value(elapsedMs);
    _shownAt.putIfAbsent(channel, () => elapsedMs);
  }

  void expire(int elapsedMs) {
    for (final channel in DualChannel.values) {
      final end = deadline(channel);
      if (end != null && elapsedMs >= end) {
        _attempts[channel] = const DualAttempt(null);
      }
    }
  }

  bool respond(DualChannel channel, int choice, int elapsedMs) {
    if (choice != 0 && choice != 1) return false;
    expire(elapsedMs);
    final start = _shownAt[channel];
    if (start == null || elapsedMs < start || _attempts.containsKey(channel)) {
      return false;
    }
    _attempts[channel] = DualAttempt(
      choice,
      latencyMs: timed && !_interrupted ? elapsedMs - start : null,
    );
    return true;
  }

  void interrupt() => _interrupted = true;
}

final class DualRun {
  DualRun({required this.seed, required this.tier, required this.timed})
    : trials = _create(seed, tier);

  static const gameId = 'MUL01';
  static const generatorVersion = 1;
  static const scoreVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final int seed;
  final DualTier tier;
  final bool timed;
  final List<DualCue> trials;
  final _results = <DualResult>[];

  int get answered => _results.length;
  bool get complete => answered == tier.rounds;
  DualCue get cue => trials[answered];

  /// Whether both answers of each finished pair were right, oldest first.
  List<bool> get marks => [
    for (final (index, result) in _results.indexed)
      if (grade(trials[index], result) case final outcome)
        outcome.spatial && outcome.number,
  ];
  int get points =>
      (100 *
              (stats(DualChannel.spatial).correct +
                  stats(DualChannel.number).correct) /
              (tier.rounds * 2))
          .round();

  static List<DualCue> _create(int seed, DualTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final matches = [for (var i = 0; i < tier.rounds; i++) i.isEven];
    final odd = List<bool>.of(matches);
    random.shuffle(matches);
    random.shuffle(odd);
    final firstChannel = DualChannel.values[random.next(2)];
    return List.unmodifiable([
      for (var index = 0; index < tier.rounds; index++)
        _cue(
          random,
          tier,
          matches[index],
          odd[index],
          index.isEven ? firstChannel : firstChannel.other,
        ),
    ]);
  }

  static DualCue _cue(
    SeededRandom random,
    DualTier tier,
    bool same,
    bool odd,
    DualChannel lead,
  ) {
    final target = random.next(9);
    return (
      target: target,
      signal: same ? target : (target + 1 + random.next(8)) % 9,
      number: 10 + 2 * random.next(45) + (odd ? 1 : 0),
      lead: lead,
      leadMs: tier.staggerMs + random.next(141) - 70,
    );
  }

  static DualGrade grade(DualCue cue, DualResult result) => (
    spatial: result.spatial.choice == (cue.target == cue.signal ? 1 : 0),
    number: result.number.choice == (cue.number.isOdd ? 1 : 0),
  );

  static void validate(DualResult result, DualTier tier, bool timed) {
    for (final attempt in [result.spatial, result.number]) {
      final choice = attempt.choice;
      final latency = attempt.latencyMs;
      if ((choice == null && (!timed || latency != null)) ||
          (choice != null && choice != 0 && choice != 1) ||
          (latency != null &&
              (!timed || latency < 0 || latency >= tier.windowMs))) {
        throw const FormatException('Invalid Dual Task response.');
      }
    }
  }

  DualGrade record(DualResult result) {
    if (complete) throw StateError('This Dual Task session is complete.');
    validate(result, tier, timed);
    final outcome = grade(cue, result);
    _results.add(result);
    return outcome;
  }

  DualStats stats(DualChannel channel) {
    var correct = 0;
    var missed = 0;
    final times = <int>[];
    for (final (index, result) in _results.indexed) {
      final outcome = grade(trials[index], result);
      final spatial = channel == DualChannel.spatial;
      final attempt = spatial ? result.spatial : result.number;
      if (attempt.choice == null) missed++;
      if (spatial ? outcome.spatial : outcome.number) {
        correct++;
        if (attempt.latencyMs case final latency?) times.add(latency);
      }
    }
    times.sort();
    final center = times.length ~/ 2;
    final median = switch (times.length) {
      0 => null,
      final length when length.isOdd => times[center],
      _ => ((times[center - 1] + times[center]) / 2).round(),
    };
    return (correct: correct, missed: missed, medianMs: median);
  }
}
