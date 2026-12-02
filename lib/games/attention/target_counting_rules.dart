import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'difference_hunt_rules.dart';

enum TargetCountingTier {
  starter(6, 3, 3, 3, 5200),
  standard(8, 3, 4, 4, 4300),
  advanced(10, 4, 4, 5, 3400);

  const TargetCountingTier(
    this.rounds,
    this.rows,
    this.columns,
    this.patches,
    this.exposureMs,
  );

  final int rounds;
  final int rows;
  final int columns;
  final int patches;
  final int exposureMs;
}

enum TargetCountingMode { untimed, timed }

final class CountingScene {
  CountingScene(this.tier, this.target, Iterable<SceneTile> scene)
    : scene = List.unmodifiable(scene);

  final TargetCountingTier tier;
  final GardenDetail target;
  final List<SceneTile> scene;

  int get count => scene.fold(
    0,
    (sum, tile) => sum + (tile.item == target ? tile.detail : 0),
  );
}

final class TargetCountingDeck {
  TargetCountingDeck({required int seed, required TargetCountingTier tier})
    : scenes = _generate(seed, tier);

  TargetCountingDeck.practice()
    : scenes = List.unmodifiable([
        CountingScene(TargetCountingTier.starter, GardenDetail.flowers, const [
          (item: GardenDetail.flowers, detail: 2),
          (item: GardenDetail.stones, detail: 3),
          (item: GardenDetail.reeds, detail: 1),
          (item: GardenDetail.mushrooms, detail: 2),
          (item: GardenDetail.flowers, detail: 1),
          (item: GardenDetail.stones, detail: 1),
          (item: GardenDetail.flowers, detail: 3),
          (item: GardenDetail.pond, detail: 2),
          (item: GardenDetail.empty, detail: 0),
        ]),
      ]);

  static const gameId = 'ATT08';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<CountingScene> scenes;

  static List<CountingScene> _generate(int seed, TargetCountingTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final items = GardenDetail.values.skip(1).toList();
    final targets = items.toList();
    random.shuffle(targets);
    final distractorCount = tier.rows * tier.columns - tier.patches;
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _scene(
          random,
          tier,
          targets[round % targets.length],
          items,
          distractorCount,
        ),
    ]);
  }

  static CountingScene _scene(
    SeededRandom random,
    TargetCountingTier tier,
    GardenDetail target,
    List<GardenDetail> items,
    int distractorCount,
  ) {
    final others = items.where((kind) => kind != target).toList();
    random.shuffle(others);
    final scene = <SceneTile>[
      (item: target, detail: 1),
      (item: target, detail: 2 + random.next(2)),
      for (var index = 2; index < tier.patches; index++)
        (item: target, detail: 1 + random.next(3)),
      for (var index = 0; index < distractorCount - 1; index++)
        (item: others[index % others.length], detail: 1 + random.next(3)),
      (item: GardenDetail.empty, detail: 0),
    ];
    random.shuffle(scene);
    return CountingScene(tier, target, scene);
  }
}

enum CountingPhase { ready, shown, answer, review }

final class TargetCountingRun implements RoundRun {
  TargetCountingRun(this.deck, this.mode);

  static const scoreVersion = 1;
  static const showAction = '!';
  static const hideAction = '~';
  static const deleteAction = '?';
  static const submitAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final TargetCountingDeck deck;
  final TargetCountingMode mode;
  var _round = 0;
  var _hits = 0;
  var _typed = '';
  var _phase = CountingPhase.ready;
  var activeMs = 0;
  var shownAt = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.scenes.length;
  @override
  bool get reviewing => phase == CountingPhase.review;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && int.parse(_typed) == puzzle.count;
  @override
  int get points => (100 * hits / roundCount).round();

  CountingScene get puzzle => deck.scenes[round];
  CountingPhase get phase => _phase;
  int get hits => _hits;
  bool get timed => mode == TargetCountingMode.timed;
  String get typed => _typed;
  int get remainingMs => (shownAt + puzzle.tier.exposureMs - activeMs).clamp(
    0,
    puzzle.tier.exposureMs,
  );

  bool _digit(String action) =>
      action.length == 1 &&
      action.codeUnitAt(0) >= 48 &&
      action.codeUnitAt(0) <= 57;

  @override
  bool canApply(String action) => switch (phase) {
    CountingPhase.ready => action == showAction,
    CountingPhase.shown => action == hideAction,
    CountingPhase.answer => switch (action) {
      submitAction || deleteAction => _typed.isNotEmpty,
      _ => _digit(action) && _typed.length < 2 && _typed != '0',
    },
    CountingPhase.review => action == advanceAction && !complete,
  };

  bool applyAt(String action, int measuredMs) {
    if (!canApply(action) || measuredMs < activeMs) return false;
    activeMs = measuredMs;
    return apply(action);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case showAction:
        _phase = CountingPhase.shown;
        shownAt = activeMs;
      case hideAction:
        _phase = CountingPhase.answer;
      case deleteAction:
        _typed = _typed.substring(0, _typed.length - 1);
      case submitAction:
        _phase = CountingPhase.review;
        if (correct) _hits++;
      case advanceAction:
        _round++;
        _typed = '';
        _phase = CountingPhase.ready;
      default:
        _typed += action;
    }
    return true;
  }
}
