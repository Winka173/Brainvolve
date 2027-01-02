import '../framework/choice_run.dart';
import '../framework/deck_cache.dart';
import '../framework/seeded_random.dart';

enum TrafficControlTier {
  starter(rounds: 4, ticks: 6, capacity: 3),
  standard(rounds: 4, ticks: 8, capacity: 2),
  advanced(rounds: 4, ticks: 10, capacity: 2);

  const TrafficControlTier({
    required this.rounds,
    required this.ticks,
    required this.capacity,
  });

  final int rounds;

  /// Signal steps in each scenario.
  final int ticks;

  /// Most cars a lane may hold before the crossing jams.
  final int capacity;
}

/// Lanes in order north, east, south, west.
const laneCount = 4;

/// The two safe signal phases; conflicting directions are never green
/// together, by construction.
enum Phase {
  northSouth('n'),
  eastWest('e');

  const Phase(this.code);
  final String code;

  bool greenFor(int lane) => this == northSouth ? lane.isEven : lane.isOdd;
}

/// Queues after applying [phases] to [arrivals], or null once any lane jams.
List<int>? simulate(
  List<List<int>> arrivals,
  List<Phase> phases,
  int capacity,
) {
  final queues = List.filled(laneCount, 0);
  for (final (t, phase) in phases.indexed) {
    for (var lane = 0; lane < laneCount; lane++) {
      queues[lane] += arrivals[t][lane];
      if (queues[lane] > capacity) return null;
      if (phase.greenFor(lane) && queues[lane] > 0) queues[lane]--;
    }
  }
  return queues;
}

final class TrafficScenario {
  TrafficScenario(Iterable<List<int>> arrivals, this.capacity)
    : arrivals = List.unmodifiable(arrivals.map(List<int>.unmodifiable));

  /// Cars arriving at each step in each lane.
  final List<List<int>> arrivals;
  final int capacity;

  int get ticks => arrivals.length;

  /// Whether [phases] never jams and leaves every lane empty at the end.
  bool clears(List<Phase> phases) {
    if (phases.length != ticks) return false;
    final queues = simulate(arrivals, phases, capacity);
    return queues != null && queues.every((q) => q == 0);
  }

  /// Every phase plan that clears the crossing, by exhaustive search.
  List<List<Phase>> get plans => [
    for (var mask = 0; mask < 1 << ticks; mask++)
      if (clears([
        for (var t = 0; t < ticks; t++)
          mask >> t & 1 == 1 ? Phase.eastWest : Phase.northSouth,
      ]))
        [
          for (var t = 0; t < ticks; t++)
            mask >> t & 1 == 1 ? Phase.eastWest : Phase.northSouth,
        ],
  ];
}

final class TrafficControlDeck {
  TrafficControlDeck({required int seed, required this.tier})
    : scenarios = _cache.get((seed, tier), () => _generate(seed, tier));

  static final _cache =
      DeckCache<(int, TrafficControlTier), List<TrafficScenario>>();

  TrafficControlDeck.practice()
    : tier = TrafficControlTier.starter,
      scenarios = List.unmodifiable([
        TrafficScenario(const [
          [1, 0, 0, 0],
          [0, 1, 0, 0],
        ], 2),
      ]);

  static const gameId = 'PRB12';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final TrafficControlTier tier;
  final List<TrafficScenario> scenarios;

  static List<TrafficScenario> _generate(int seed, TrafficControlTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  static TrafficScenario _build(SeededRandom random, TrafficControlTier tier) {
    while (true) {
      final arrivals = [
        for (var t = 0; t < tier.ticks; t++)
          [
            for (var lane = 0; lane < laneCount; lane++)
              // No new cars in the final step, so the last queue can clear.
              t < tier.ticks - 1 && random.next(3) == 0 ? 1 : 0,
          ],
      ];
      final scenario = TrafficScenario(arrivals, tier.capacity);
      final plans = scenario.plans.length;
      // Solvable, but only by a small share of all plans.
      if (plans == 0 || plans * 8 > 1 << tier.ticks) continue;
      return scenario;
    }
  }
}

final class TrafficControlRun implements RoundRun {
  TrafficControlRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const giveUpAction = '+';
  static const undoAction = 'z';
  static const restartAction = 'c';
  static const editLimit = 200;
  static String phaseAction(Phase phase) => phase.code;

  final TrafficControlDeck deck;
  final _phases = <Phase>[];
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  TrafficScenario get scenario => deck.scenarios[round];
  List<Phase> get phases => List.unmodifiable(_phases);
  int get tick => _phases.length;
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  /// Queues now, or null when the crossing has jammed.
  List<int>? get queues =>
      simulate(scenario.arrivals, _phases, scenario.capacity);
  bool get jammed => queues == null;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.scenarios.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && scenario.clears(_phases);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == giveUpAction) return true;
    if (exhausted) return false;
    if (action == undoAction || action == restartAction) {
      return _phases.isNotEmpty;
    }
    final phase = Phase.values.where((p) => p.code == action).firstOrNull;
    return phase != null && !jammed && tick < scenario.ticks;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _reset();
      case giveUpAction:
        _reviewing = true;
      case undoAction:
        _edits++;
        _phases.removeLast();
      case restartAction:
        _edits++;
        _phases.clear();
      default:
        _edits++;
        _phases.add(Phase.values.firstWhere((p) => p.code == action));
        // The scenario ends itself once the last step is signalled.
        if (tick == scenario.ticks && !jammed) {
          _reviewing = true;
          if (correct) _totalCorrect++;
        }
    }
    return true;
  }

  void _reset() {
    _phases.clear();
    _edits = 0;
  }
}
