import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum ControlCenterTier {
  starter(rounds: 3, systems: 2, ticks: 8),
  standard(rounds: 3, systems: 3, ticks: 10),
  advanced(rounds: 3, systems: 4, ticks: 12);

  const ControlCenterTier({
    required this.rounds,
    required this.systems,
    required this.ticks,
  });

  final int rounds;
  final int systems;

  /// Ticks to keep every subsystem below its limit.
  final int ticks;
}

/// A subsystem's load rises by [rate] each tick it is not serviced, and it
/// overloads when the load reaches [limit].
typedef Subsystem = ({int start, int rate, int limit});

/// Loads after servicing [pick]: it drops to zero, every other rises.
List<int> step(List<Subsystem> systems, List<int> loads, int pick) => [
  for (var i = 0; i < systems.length; i++)
    i == pick ? 0 : loads[i] + systems[i].rate,
];

bool overloaded(List<Subsystem> systems, List<int> loads) => [
  for (var i = 0; i < systems.length; i++) loads[i] >= systems[i].limit,
].any((o) => o);

final class ControlRoom {
  ControlRoom(Iterable<Subsystem> systems, this.ticks)
    : systems = List.unmodifiable(systems);

  final List<Subsystem> systems;
  final int ticks;

  List<int> get startLoads => [for (final s in systems) s.start];

  /// Whether [picks] keeps every subsystem below its limit for every tick.
  bool survives(List<int> picks) {
    if (picks.length != ticks) return false;
    var loads = startLoads;
    for (final pick in picks) {
      loads = step(systems, loads, pick);
      if (overloaded(systems, loads)) return false;
    }
    return true;
  }

  /// A surviving plan by depth-first search with memoised dead states, or
  /// null when every plan overloads: the feasibility oracle.
  List<int>? plan() {
    final dead = <String>{};
    final picks = <int>[];
    bool go(int t, List<int> loads) {
      if (t == ticks) return true;
      final key = '$t:${loads.join(',')}';
      if (dead.contains(key)) return false;
      for (var pick = 0; pick < systems.length; pick++) {
        final next = step(systems, loads, pick);
        if (overloaded(systems, next)) continue;
        picks.add(pick);
        if (go(t + 1, next)) return true;
        picks.removeLast();
      }
      dead.add(key);
      return false;
    }

    return go(0, startLoads) ? picks : null;
  }

  /// Servicing subsystems strictly in turn, the hasty plan.
  bool get roundRobinWorks =>
      survives([for (var t = 0; t < ticks; t++) t % systems.length]);

  /// Always servicing the fullest subsystem relative to its limit.
  bool get greedyWorks {
    var loads = startLoads;
    for (var t = 0; t < ticks; t++) {
      var pick = 0;
      for (var i = 1; i < systems.length; i++) {
        if (loads[i] * systems[pick].limit > loads[pick] * systems[i].limit) {
          pick = i;
        }
      }
      loads = step(systems, loads, pick);
      if (overloaded(systems, loads)) return false;
    }
    return true;
  }
}

final class ControlCenterDeck {
  ControlCenterDeck({required int seed, required this.tier})
    : rooms = _generate(seed, tier);

  ControlCenterDeck.practice()
    : tier = ControlCenterTier.starter,
      rooms = List.unmodifiable([
        ControlRoom(const [
          (start: 2, rate: 1, limit: 4),
          (start: 0, rate: 1, limit: 4),
        ], 2),
      ]);

  static const gameId = 'MUL10';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final ControlCenterTier tier;
  final List<ControlRoom> rooms;

  static List<ControlRoom> _generate(int seed, ControlCenterTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  /// Rooms must be survivable, but not by taking turns, so faster
  /// subsystems need servicing more often; above Starter, servicing the
  /// fullest one must fail too.
  static ControlRoom _build(SeededRandom random, ControlCenterTier tier) {
    while (true) {
      final systems = [
        for (var i = 0; i < tier.systems; i++)
          () {
            final rate = 1 + random.next(3);
            final limit =
                rate * (1 + random.next(tier.systems)) + 1 + random.next(3);
            return (
              start: random.next(limit ~/ 2 + 1),
              rate: rate,
              limit: limit,
            );
          }(),
      ];
      final room = ControlRoom(systems, tier.ticks);
      if (room.plan() == null || room.roundRobinWorks) continue;
      if (tier != ControlCenterTier.starter && room.greedyWorks) continue;
      return room;
    }
  }
}

final class ControlCenterRun implements RoundRun {
  ControlCenterRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const giveUpAction = '+';
  static const undoAction = 'z';
  static const restartAction = 'c';

  /// A tick passes without a service, as when live ticking runs out the
  /// clock; every load rises.
  static const idleAction = 'i';
  static const editLimit = 300;
  static const _systemBase = 0x0C00;
  static String serviceAction(int system) =>
      String.fromCharCode(_systemBase + system);

  final ControlCenterDeck deck;
  final _picks = <int>[];
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  ControlRoom get room => deck.rooms[round];
  List<int> get picks => List.unmodifiable(_picks);
  int get tick => _picks.length;
  List<int> get loads {
    var loads = room.startLoads;
    for (final pick in _picks) {
      loads = step(room.systems, loads, pick);
    }
    return loads;
  }

  bool get failed => overloaded(room.systems, loads);
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.rooms.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && room.survives(_picks);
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
      return _picks.isNotEmpty;
    }
    if (action.length != 1 || failed || tick >= room.ticks) return false;
    if (action == idleAction) return true;
    final s = action.codeUnitAt(0) - _systemBase;
    return s >= 0 && s < room.systems.length;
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
        _picks.removeLast();
      case restartAction:
        _edits++;
        _picks.clear();
      default:
        _edits++;
        _picks.add(
          action == idleAction ? -1 : action.codeUnitAt(0) - _systemBase,
        );
        if (tick == room.ticks && !failed) {
          _reviewing = true;
          _totalCorrect++;
        }
    }
    return true;
  }

  void _reset() {
    _picks.clear();
    _edits = 0;
  }
}
