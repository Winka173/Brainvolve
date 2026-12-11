import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum GearPuzzleTier {
  starter(rounds: 5, axles: 1),
  standard(rounds: 5, axles: 2),
  advanced(rounds: 5, axles: 3);

  const GearPuzzleTier({required this.rounds, required this.axles});

  final int rounds;

  /// Axles after the driver; every axle but the last carries two gears.
  final int axles;
}

/// Tooth counts a gear may have.
const gearSizes = [8, 12, 16, 24, 36];

int gcd(int a, int b) => b == 0 ? a : gcd(b, a % b);

/// An exact turning ratio and direction of the last axle per driver turn.
typedef Turn = ({int over, int under, bool clockwise});

Turn reduce(int over, int under, bool clockwise) {
  final g = gcd(over, under);
  return (over: over ~/ g, under: under ~/ g, clockwise: clockwise);
}

final class GearPuzzle {
  GearPuzzle({required this.driver, required this.axles, required this.target});

  /// Teeth on the driver, which turns clockwise.
  final int driver;
  final int axles;
  final Turn target;

  /// Gear slots the player sets: input and output gears, with only an input
  /// on the last axle.
  int get slots => 2 * axles - 1;

  /// The last axle's turn for gear sizes [teeth] (indexes into [gearSizes])
  /// and whether an idler sits before the last axle. Each mesh reverses
  /// direction; gears sharing an axle turn together.
  Turn turn(List<int> teeth, bool idler) {
    var over = driver, under = 1;
    for (var a = 0; a < axles; a++) {
      under *= gearSizes[teeth[2 * a]];
      if (a < axles - 1) over *= gearSizes[teeth[2 * a + 1]];
    }
    final meshes = axles + (idler ? 1 : 0);
    return reduce(over, under, meshes.isEven);
  }

  bool meets(List<int> teeth, bool idler) => turn(teeth, idler) == target;

  /// Every setting as (sizes, idler), for exhaustive checks.
  Iterable<(List<int>, bool)> get settings sync* {
    final total = [
      for (var s = 0; s < slots; s++) gearSizes.length,
    ].fold(1, (a, b) => a * b);
    for (var code = 0; code < total; code++) {
      var rest = code;
      final teeth = [
        for (var s = 0; s < slots; s++)
          () {
            final v = rest % gearSizes.length;
            rest ~/= gearSizes.length;
            return v;
          }(),
      ];
      yield (teeth, false);
      yield (teeth, true);
    }
  }
}

final class GearPuzzleDeck {
  GearPuzzleDeck({required int seed, required this.tier})
    : puzzles = _generate(seed, tier);

  GearPuzzleDeck.practice()
    : tier = GearPuzzleTier.starter,
      puzzles = List.unmodifiable([
        GearPuzzle(
          driver: 24,
          axles: 1,
          target: (over: 2, under: 1, clockwise: false),
        ),
      ]);

  static const gameId = 'PRB13';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final GearPuzzleTier tier;
  final List<GearPuzzle> puzzles;

  static List<GearPuzzle> _generate(int seed, GearPuzzleTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  /// Plants random sizes and an idler choice; the resulting turn is the
  /// target. Targets reachable by too many settings are rejected.
  static GearPuzzle _build(SeededRandom random, GearPuzzleTier tier) {
    while (true) {
      final driver = gearSizes[1 + random.next(gearSizes.length - 1)];
      final probe = GearPuzzle(
        driver: driver,
        axles: tier.axles,
        target: (over: 1, under: 1, clockwise: true),
      );
      final teeth = [
        for (var s = 0; s < probe.slots; s++) random.next(gearSizes.length),
      ];
      final target = probe.turn(teeth, random.next(2) == 0);
      // A same-speed answer is too easy to guess.
      if (target.over == target.under) continue;
      final puzzle = GearPuzzle(
        driver: driver,
        axles: tier.axles,
        target: target,
      );
      if (puzzle.meets(List.filled(puzzle.slots, 0), false)) continue;
      final all = puzzle.settings.length;
      final good = puzzle.settings
          .where((s) => puzzle.meets(s.$1, s.$2))
          .length;
      if (good * 10 > all) continue;
      return puzzle;
    }
  }
}

final class GearPuzzleRun implements RoundRun {
  GearPuzzleRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const idlerAction = 'i';
  static const editLimit = 200;
  static const _slotBase = 0x0C00;
  static String slotAction(int slot) => String.fromCharCode(_slotBase + slot);

  final GearPuzzleDeck deck;
  final _teeth = <int>[];
  var _idler = false;
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  GearPuzzle get puzzle => deck.puzzles[round];
  List<int> get teeth => List.unmodifiable(_teeth);
  bool get idler => _idler;
  Turn get turn => puzzle.turn(_teeth, _idler);
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && puzzle.meets(_teeth, _idler);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return true;
    if (exhausted || action.length != 1) return false;
    if (action == idlerAction) return true;
    final slot = action.codeUnitAt(0) - _slotBase;
    return slot >= 0 && slot < _teeth.length;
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
      case idlerAction:
        _edits++;
        _idler = !_idler;
      default:
        _edits++;
        final slot = action.codeUnitAt(0) - _slotBase;
        _teeth[slot] = (_teeth[slot] + 1) % gearSizes.length;
    }
    return true;
  }

  void _reset() {
    _teeth
      ..clear()
      ..addAll(List.filled(puzzle.slots, 0));
    _idler = false;
    _edits = 0;
  }
}
