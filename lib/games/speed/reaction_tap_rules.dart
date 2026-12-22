import '../framework/seeded_random.dart';

enum ReactionTier {
  starter(8, 1300, 3100, 2200),
  standard(10, 1100, 3700, 1600),
  advanced(12, 800, 4100, 1200);

  const ReactionTier(
    this.rounds,
    this.minWaitMs,
    this.maxWaitMs,
    this.windowMs,
  );

  final int rounds;
  final int minWaitMs;
  final int maxWaitMs;
  final int windowMs;
  Duration get minWait => Duration(milliseconds: minWaitMs);
  Duration get maxWait => Duration(milliseconds: maxWaitMs);
  Duration get window => Duration(milliseconds: windowMs);
}

final class ReactionPlan {
  ReactionPlan({required this.seed, required this.tier}) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final unique = <int>{};
    final offsets = <int>[];
    for (var index = 0; index < tier.rounds; index++) {
      var offset = random.next(_span);
      while (!unique.add(offset)) {
        offset = (offset + 1) % _span;
      }
      offsets.add(offset);
    }
    _offsets = List.unmodifiable(offsets);
  }

  static const gameId = 'SPD01';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final int seed;
  final ReactionTier tier;
  late final List<int> _offsets;
  int get _span => tier.maxWaitMs - tier.minWaitMs + 1;

  Duration delay(int index, {required int attempt}) {
    RangeError.checkNotNegative(attempt, 'attempt');
    final jitter = (attempt % _span) * 997;
    return Duration(
      milliseconds: tier.minWaitMs + (_offsets[index] + jitter) % _span,
    );
  }
}

enum ReactionPhase {
  waiting,
  preparingSignal,
  signalVisible,
  resolved,
  interrupted,
}

enum ReactionOutcome { hit, early, missed }

typedef ReactionResult = ({ReactionOutcome kind, Duration? elapsed});

final class ReactionTrial {
  ReactionTrial({
    required this.wait,
    required this.window,
    required Duration Function() now,
  }) : _now = now,
       _started = now() {
    if (wait <= Duration.zero || (window != null && window! <= Duration.zero)) {
      throw ArgumentError('Reaction timing intervals must be positive.');
    }
  }

  final Duration wait;
  final Duration? window;
  final Duration Function() _now;
  final Duration _started;
  ReactionPhase _phase = ReactionPhase.waiting;
  Duration? _presented;

  ReactionPhase get phase => _phase;
  Duration get waitRemaining => _nonNegative(wait - (_now() - _started));
  Duration? get responseRemaining {
    final limit = window;
    return limit == null ? null : _nonNegative(limit - (_now() - _presented!));
  }

  bool prepareSignal() {
    if (_phase != ReactionPhase.waiting || waitRemaining > Duration.zero) {
      return false;
    }
    _phase = ReactionPhase.preparingSignal;
    return true;
  }

  bool presentSignal() {
    if (_phase != ReactionPhase.preparingSignal) return false;
    _presented = _now();
    _phase = ReactionPhase.signalVisible;
    return true;
  }

  ReactionResult? press() => switch (_phase) {
    ReactionPhase.waiting ||
    ReactionPhase.preparingSignal => _resolve(ReactionOutcome.early),
    ReactionPhase.signalVisible => _grade(_now() - _presented!),
    ReactionPhase.resolved || ReactionPhase.interrupted => null,
  };

  ReactionResult? expire() =>
      _phase == ReactionPhase.signalVisible &&
          responseRemaining == Duration.zero
      ? _resolve(ReactionOutcome.missed)
      : null;

  bool interrupt() {
    if (_phase == ReactionPhase.resolved ||
        _phase == ReactionPhase.interrupted) {
      return false;
    }
    _phase = ReactionPhase.interrupted;
    return true;
  }

  ReactionResult _grade(Duration elapsed) {
    final limit = window;
    return limit != null && elapsed >= limit
        ? _resolve(ReactionOutcome.missed)
        : _resolve(ReactionOutcome.hit, elapsed);
  }

  ReactionResult _resolve(ReactionOutcome kind, [Duration? elapsed]) {
    _phase = ReactionPhase.resolved;
    return (kind: kind, elapsed: elapsed);
  }

  static Duration _nonNegative(Duration value) =>
      value.isNegative ? Duration.zero : value;
}

final class ReactionRun {
  ReactionRun(this.plan);

  static const scoreVersion = 1;
  final ReactionPlan plan;
  final _results = <ReactionResult>[];

  int get answered => _results.length;
  bool get complete => answered == plan.tier.rounds;

  /// Whether each recorded trial was on time, oldest first.
  List<bool> get marks => [
    for (final result in _results) result.kind == ReactionOutcome.hit,
  ];
  int get hits => _count(ReactionOutcome.hit);
  int get early => _count(ReactionOutcome.early);
  int get missed => _count(ReactionOutcome.missed);
  int get points => (100 * hits / plan.tier.rounds).round();

  int _count(ReactionOutcome outcome) =>
      _results.where((result) => result.kind == outcome).length;

  Duration? get median {
    final values = _results.map((result) => result.elapsed).nonNulls.toList()
      ..sort();
    if (values.isEmpty) return null;
    final center = values.length ~/ 2;
    return values.length.isOdd
        ? values[center]
        : Duration(
            microseconds:
                (values[center - 1].inMicroseconds +
                    values[center].inMicroseconds) ~/
                2,
          );
  }

  void record(ReactionResult result) {
    if (complete) throw StateError('This reaction session is complete.');
    if (!validResult(result, plan.tier)) {
      throw ArgumentError('Invalid reaction result.');
    }
    _results.add(result);
  }

  static bool validResult(ReactionResult result, ReactionTier tier) {
    final elapsed = result.elapsed;
    return (elapsed != null) == (result.kind == ReactionOutcome.hit) &&
        (elapsed == null || (!elapsed.isNegative && elapsed < tier.window));
  }
}
