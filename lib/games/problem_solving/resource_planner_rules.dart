import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

export '../speed/color_rush_rules.dart' show RushCategory;

enum ResourcePlannerTier {
  starter(rounds: 4, doors: 4, helpers: 4, maxLoad: 1),
  standard(rounds: 5, doors: 6, helpers: 4, maxLoad: 2),
  advanced(rounds: 5, doors: 8, helpers: 5, maxLoad: 2);

  const ResourcePlannerTier({
    required this.rounds,
    required this.doors,
    required this.helpers,
    required this.maxLoad,
  });

  final int rounds;
  final int doors;
  final int helpers;

  /// Most doors one helper can open.
  final int maxLoad;
}

/// A helper carries some keys and can open up to [load] doors.
final class Helper {
  Helper(Iterable<int> keys, this.load) : keys = Set.unmodifiable(keys);

  final Set<int> keys;
  final int load;
}

final class PlannerPuzzle {
  PlannerPuzzle(Iterable<int> doors, Iterable<Helper> helpers)
    : doors = List.unmodifiable(doors),
      helpers = List.unmodifiable(helpers);

  /// The key colour each door needs.
  final List<int> doors;
  final List<Helper> helpers;

  /// Whether [plan] (a helper per door, or null) opens every door within
  /// every helper's keys and load.
  bool meets(List<int?> plan) {
    final used = List.filled(helpers.length, 0);
    for (final (door, helper) in plan.indexed) {
      if (helper == null) return false;
      if (!helpers[helper].keys.contains(doors[door])) return false;
      if (++used[helper] > helpers[helper].load) return false;
    }
    return true;
  }

  /// A feasible plan by augmenting paths, or null when none exists: the
  /// feasibility oracle.
  List<int?>? feasible() {
    final plan = List<int?>.filled(doors.length, null);
    final assigned = [for (final _ in helpers) <int>[]];
    bool augment(int door, Set<int> seen) {
      for (var h = 0; h < helpers.length; h++) {
        if (!helpers[h].keys.contains(doors[door]) || !seen.add(h)) continue;
        if (assigned[h].length < helpers[h].load) {
          assigned[h].add(door);
          plan[door] = h;
          return true;
        }
        for (final other in [...assigned[h]]) {
          if (augment(other, seen)) {
            assigned[h]
              ..remove(other)
              ..add(door);
            plan[door] = h;
            return true;
          }
        }
      }
      return false;
    }

    for (var door = 0; door < doors.length; door++) {
      if (!augment(door, {})) return null;
    }
    return plan;
  }

  /// The plan a hasty player makes: each door to the first helper with room.
  bool get greedyWorks {
    final used = List.filled(helpers.length, 0);
    for (final key in doors) {
      final h = [
        for (var i = 0; i < helpers.length; i++)
          if (helpers[i].keys.contains(key) && used[i] < helpers[i].load) i,
      ].firstOrNull;
      if (h == null) return false;
      used[h]++;
    }
    return true;
  }
}

final class ResourcePlannerDeck {
  ResourcePlannerDeck({required int seed, required this.tier})
    : puzzles = _generate(seed, tier);

  ResourcePlannerDeck.practice()
    : tier = ResourcePlannerTier.starter,
      puzzles = List.unmodifiable([
        PlannerPuzzle(
          const [0, 1],
          [
            Helper(const [0, 1], 1),
            Helper(const [1], 1),
          ],
        ),
      ]);

  static const gameId = 'PRB07';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final ResourcePlannerTier tier;
  final List<PlannerPuzzle> puzzles;

  static List<PlannerPuzzle> _generate(int seed, ResourcePlannerTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  /// Plants a plan that uses every helper's load exactly, then hands out
  /// spare keys so that the hasty first-helper plan fails.
  static PlannerPuzzle _build(SeededRandom random, ResourcePlannerTier tier) {
    while (true) {
      final loads = [
        for (var h = 0; h < tier.helpers; h++) 1 + random.next(tier.maxLoad),
      ];
      final total = loads.fold(0, (a, b) => a + b);
      if (total < tier.doors) continue;
      final owner = <int>[
        for (var h = 0; h < tier.helpers; h++)
          for (var k = 0; k < loads[h]; k++) h,
      ];
      random.shuffle(owner);
      final planted = owner.take(tier.doors).toList();
      final doors = [for (var d = 0; d < tier.doors; d++) random.next(4)];
      final keys = [for (var h = 0; h < tier.helpers; h++) <int>{}];
      for (final (door, h) in planted.indexed) {
        keys[h].add(doors[door]);
      }
      for (var h = 0; h < tier.helpers; h++) {
        for (var extra = random.next(3); extra > 0; extra--) {
          keys[h].add(random.next(4));
        }
      }
      if (keys.any((k) => k.isEmpty)) continue;
      final puzzle = PlannerPuzzle(doors, [
        for (var h = 0; h < tier.helpers; h++) Helper(keys[h], loads[h]),
      ]);
      if (puzzle.feasible() == null) continue;
      if (tier != ResourcePlannerTier.starter && puzzle.greedyWorks) continue;
      return puzzle;
    }
  }
}

final class ResourcePlannerRun implements RoundRun {
  ResourcePlannerRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const clearAction = 'c';
  static const editLimit = 200;
  static const _doorBase = 0x0C00;
  static String doorAction(int door) => String.fromCharCode(_doorBase + door);

  final ResourcePlannerDeck deck;
  final _plan = <int?>[];
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  PlannerPuzzle get puzzle => deck.puzzles[round];
  List<int?> get plan => List.unmodifiable(_plan);
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  /// Doors given to [helper] in the current plan.
  int load(int helper) => _plan.where((h) => h == helper).length;

  /// Helpers holding the key [door] needs, in order.
  List<int> eligible(int door) => [
    for (var h = 0; h < puzzle.helpers.length; h++)
      if (puzzle.helpers[h].keys.contains(puzzle.doors[door])) h,
  ];

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && puzzle.meets(_plan);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) {
      return _plan.every((h) => h != null) || exhausted;
    }
    if (exhausted || action.length != 1) return false;
    if (action == clearAction) return _plan.any((h) => h != null);
    final door = action.codeUnitAt(0) - _doorBase;
    return door >= 0 && door < _plan.length;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _reset();
      case checkAction:
        _reviewing = true;
        if (correct) _totalCorrect++;
      case clearAction:
        _edits++;
        _plan.fillRange(0, _plan.length, null);
      default:
        _edits++;
        // Cycle through the helpers holding the right key, then none.
        final door = action.codeUnitAt(0) - _doorBase;
        final options = eligible(door);
        final at = _plan[door] == null ? -1 : options.indexOf(_plan[door]!);
        _plan[door] = at + 1 < options.length ? options[at + 1] : null;
    }
    return true;
  }

  void _reset() {
    _plan
      ..clear()
      ..addAll(List<int?>.filled(puzzle.doors.length, null));
    _edits = 0;
  }
}
