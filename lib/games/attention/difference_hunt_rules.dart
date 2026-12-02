import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum GardenDetail { empty, flowers, stones, mushrooms, lantern, reeds, pond }

enum SceneChange { replace, addOrRemove, detail }

typedef SceneTile = ({GardenDetail item, int detail});

enum DifferenceHuntTier {
  starter(5, 3, 3, 2, [SceneChange.replace, SceneChange.addOrRemove]),
  standard(6, 3, 4, 3, SceneChange.values),
  advanced(7, 4, 4, 4, SceneChange.values);

  const DifferenceHuntTier(
    this.rounds,
    this.rows,
    this.columns,
    this.count,
    this.types,
  );

  final int rounds;
  final int rows;
  final int columns;
  final int count;
  final List<SceneChange> types;
}

final class DifferenceHuntPuzzle {
  DifferenceHuntPuzzle._(
    this.tier,
    Iterable<SceneTile> before,
    Iterable<SceneTile> after,
    Map<int, SceneChange> changes,
  ) : before = List.unmodifiable(before),
      after = List.unmodifiable(after),
      changes = Map.unmodifiable(changes);

  final DifferenceHuntTier tier;
  final List<SceneTile> before;
  final List<SceneTile> after;
  final Map<int, SceneChange> changes;

  int get slots => before.length;
}

final class DifferenceHuntDeck {
  DifferenceHuntDeck({required int seed, required DifferenceHuntTier tier})
    : puzzles = _generate(seed, tier);

  DifferenceHuntDeck.practice() : puzzles = List.unmodifiable([_practice()]);

  static const gameId = 'ATT05';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  static const _empty = (item: GardenDetail.empty, detail: 0);

  final List<DifferenceHuntPuzzle> puzzles;

  static DifferenceHuntPuzzle _practice() {
    const before = [
      (item: GardenDetail.flowers, detail: 2),
      (item: GardenDetail.stones, detail: 1),
      _empty,
      (item: GardenDetail.pond, detail: 2),
      _empty,
      (item: GardenDetail.reeds, detail: 2),
      (item: GardenDetail.mushrooms, detail: 2),
      (item: GardenDetail.lantern, detail: 1),
      (item: GardenDetail.flowers, detail: 1),
    ];
    final after = before.toList();
    after[1] = (item: GardenDetail.lantern, detail: 1);
    after[4] = (item: GardenDetail.stones, detail: 2);
    return DifferenceHuntPuzzle._(DifferenceHuntTier.starter, before, after, {
      1: SceneChange.replace,
      4: SceneChange.addOrRemove,
    });
  }

  static List<DifferenceHuntPuzzle> _generate(
    int seed,
    DifferenceHuntTier tier,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var index = 0; index < tier.rounds; index++)
        _puzzle(random, tier, index),
    ]);
  }

  static DifferenceHuntPuzzle _puzzle(
    SeededRandom random,
    DifferenceHuntTier tier,
    int round,
  ) {
    final kinds = GardenDetail.values.skip(1).toList();
    final size = tier.rows * tier.columns;
    final cells = List.generate(size, (cell) => cell);
    random.shuffle(cells);
    final plan = [
      for (var index = 0; index < tier.count; index++)
        tier.types[(round + index) % tier.types.length],
    ];
    random.shuffle(plan);
    final before = <SceneTile>[
      for (var cell = 0; cell < size; cell++)
        random.next(5) == 0
            ? _empty
            : (
                item: kinds[random.next(kinds.length)],
                detail: 1 + random.next(3),
              ),
    ];
    final after = before.toList();
    final mask = <int, SceneChange>{};
    for (final (index, change) in plan.indexed) {
      final cell = cells[index];
      var original = before[cell];
      if (change != SceneChange.addOrRemove && original == _empty) {
        original = (
          item: kinds[random.next(kinds.length)],
          detail: 1 + random.next(3),
        );
        before[cell] = original;
      }
      after[cell] = switch (change) {
        SceneChange.replace => (
          item: kinds
              .where((kind) => kind != original.item)
              .elementAt(random.next(kinds.length - 1)),
          detail: original.detail,
        ),
        SceneChange.addOrRemove =>
          original == _empty
              ? (
                  item: kinds[random.next(kinds.length)],
                  detail: 1 + random.next(3),
                )
              : _empty,
        SceneChange.detail => (
          item: original.item,
          detail: 1 + (original.detail + random.next(2)) % 3,
        ),
      };
      mask[cell] = change;
    }
    return DifferenceHuntPuzzle._(tier, before, after, mask);
  }
}

final class DifferenceHuntRun implements RoundRun {
  DifferenceHuntRun(this.deck);

  static const scoreVersion = 1;
  static const gradeAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final DifferenceHuntDeck deck;
  final _picked = <int>{};
  var _round = 0;
  var _hits = 0;
  var _reviewing = false;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && matches == puzzle.changes.length;
  @override
  int get points => (100 * hits / (puzzle.changes.length * roundCount)).round();

  DifferenceHuntPuzzle get puzzle => deck.puzzles[round];
  Set<int> get picked => Set.unmodifiable(_picked);
  int get hits => _hits;
  int get matches => _picked.where(puzzle.changes.containsKey).length;

  static String pick(int cell) => cell.toRadixString(36);

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == gradeAction) return _picked.length == puzzle.changes.length;
    final cell = int.tryParse(action, radix: 36);
    return cell != null &&
        cell >= 0 &&
        cell < puzzle.slots &&
        pick(cell) == action &&
        (_picked.contains(cell) || _picked.length < puzzle.changes.length);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _picked.clear();
        _reviewing = false;
      case gradeAction:
        _hits += matches;
        _reviewing = true;
      default:
        final cell = int.parse(action, radix: 36);
        if (!_picked.remove(cell)) _picked.add(cell);
    }
    return true;
  }
}
