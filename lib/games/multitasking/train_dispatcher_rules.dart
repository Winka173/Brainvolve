import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

export '../speed/color_rush_rules.dart' show RushCategory;

enum TrainDispatcherTier {
  starter(rounds: 3, depth: 2, trains: 4, slack: 2),
  standard(rounds: 3, depth: 3, trains: 6, slack: 1),
  advanced(rounds: 3, depth: 3, trains: 8, slack: 0);

  const TrainDispatcherTier({
    required this.rounds,
    required this.depth,
    required this.trains,
    required this.slack,
  });

  final int rounds;

  /// Switch levels; there are 2^depth platforms.
  final int depth;
  final int trains;

  /// Switch flips allowed beyond the fewest possible.
  final int slack;
}

/// A switch tree in heap order: switch i leads left to 2i+1 and right to
/// 2i+2. Leaves are platforms, numbered left to right.
final class RailYard {
  RailYard({
    required this.depth,
    required Iterable<int> platforms,
    required Iterable<int> trains,
    required this.budget,
  }) : platforms = List.unmodifiable(platforms),
       trains = List.unmodifiable(trains);

  final int depth;

  /// The colour of each platform; each colour has two platforms.
  final List<int> platforms;

  /// The colour of each train, in arrival order.
  final List<int> trains;

  /// Most switch flips allowed over the whole round.
  final int budget;

  int get switches => (1 << depth) - 1;

  /// The platform reached with switch states [on] (true is right).
  int route(List<bool> on) {
    var node = 0;
    for (var level = 0; level < depth; level++) {
      node = 2 * node + (on[node] ? 2 : 1);
    }
    return node - switches;
  }

  /// Switch settings along the path to [platform], as switch to state.
  Map<int, bool> path(int platform) {
    final out = <int, bool>{};
    var node = platform + switches;
    while (node > 0) {
      final parent = (node - 1) ~/ 2;
      out[parent] = node == 2 * parent + 2;
      node = parent;
    }
    return out;
  }

  /// The fewest flips that send every train to a free platform of its
  /// colour, from all switches left, by trying every platform choice.
  int get fewestFlips {
    var best = 1 << 30;
    void go(int train, List<bool> on, Set<int> used, int flips) {
      if (flips >= best) return;
      if (train == trains.length) {
        best = flips;
        return;
      }
      for (var p = 0; p < platforms.length; p++) {
        if (platforms[p] != trains[train] || used.contains(p)) continue;
        final next = [...on];
        var cost = 0;
        for (final MapEntry(key: s, value: state) in path(p).entries) {
          if (next[s] != state) {
            next[s] = state;
            cost++;
          }
        }
        go(train + 1, next, {...used, p}, flips + cost);
      }
    }

    go(0, List.filled(switches, false), {}, 0);
    return best;
  }
}

final class TrainDispatcherDeck {
  TrainDispatcherDeck({required int seed, required this.tier})
    : yards = _generate(seed, tier);

  TrainDispatcherDeck.practice()
    : tier = TrainDispatcherTier.starter,
      yards = List.unmodifiable([
        RailYard(
          depth: 1,
          platforms: const [0, 1],
          trains: const [1],
          budget: 1,
        ),
      ]);

  static const gameId = 'MUL04';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final TrainDispatcherTier tier;
  final List<RailYard> yards;

  static List<RailYard> _generate(int seed, TrainDispatcherTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  static RailYard _build(SeededRandom random, TrainDispatcherTier tier) {
    final colours = (1 << tier.depth) ~/ 2;
    final platforms = [
      for (var c = 0; c < colours; c++) ...[c, c],
    ];
    random.shuffle(platforms);
    // Each colour can take at most its two platforms' worth of trains.
    final pool = [
      for (var c = 0; c < colours; c++) ...[c, c],
    ];
    random.shuffle(pool);
    final trains = pool.take(tier.trains).toList();
    final probe = RailYard(
      depth: tier.depth,
      platforms: platforms,
      trains: trains,
      budget: 0,
    );
    return RailYard(
      depth: tier.depth,
      platforms: platforms,
      trains: trains,
      budget: probe.fewestFlips + tier.slack,
    );
  }
}

final class TrainDispatcherRun implements RoundRun {
  TrainDispatcherRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const dispatchAction = 'd';
  static const giveUpAction = '+';
  static const undoAction = 'z';
  static const restartAction = 'c';
  static const editLimit = 300;
  static const _switchBase = 0x0C00;
  static String flipAction(int s) => String.fromCharCode(_switchBase + s);

  final TrainDispatcherDeck deck;
  final _on = <bool>[];
  final _parked = <int?>[];
  final _history = <(List<bool>, List<int?>, int)>[];
  var _flips = 0;
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;
  var _failed = false;

  RailYard get yard => deck.yards[round];
  List<bool> get on => List.unmodifiable(_on);

  /// The train parked on each platform, if any.
  List<int?> get parked => List.unmodifiable(_parked);
  int get flips => _flips;
  int get left => yard.budget - _flips;

  /// Index of the next train to dispatch.
  int get next => _parked.where((p) => p != null).length;
  bool get failed => _failed;
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.yards.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && !_failed && next == yard.trains.length;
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
      return _history.isNotEmpty;
    }
    if (_failed) return false;
    if (action == dispatchAction) return next < yard.trains.length;
    if (action.length != 1 || left <= 0) return false;
    final s = action.codeUnitAt(0) - _switchBase;
    return s >= 0 && s < _on.length;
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
        _failed = true;
      case undoAction:
        _edits++;
        final (on, parked, flips) = _history.removeLast();
        _on.setAll(0, on);
        _parked.setAll(0, parked);
        _flips = flips;
        _failed = false;
      case restartAction:
        _edits++;
        _history.clear();
        _start();
      case dispatchAction:
        _edits++;
        _remember();
        final train = next;
        final platform = yard.route(_on);
        // A wrong colour or an occupied platform is a failed dispatch.
        if (_parked[platform] != null ||
            yard.platforms[platform] != yard.trains[train]) {
          _failed = true;
          return true;
        }
        _parked[platform] = train;
        if (next == yard.trains.length) {
          _reviewing = true;
          _totalCorrect++;
        }
      default:
        _edits++;
        _remember();
        final s = action.codeUnitAt(0) - _switchBase;
        _on[s] = !_on[s];
        _flips++;
    }
    return true;
  }

  void _remember() => _history.add(([..._on], [..._parked], _flips));

  void _start() {
    _on
      ..clear()
      ..addAll(List.filled(yard.switches, false));
    _parked
      ..clear()
      ..addAll(List<int?>.filled(yard.platforms.length, null));
    _flips = 0;
    _failed = false;
  }

  void _reset() {
    _history.clear();
    _start();
    _edits = 0;
  }
}
