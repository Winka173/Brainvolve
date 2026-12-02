import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum SnapshotObject { arrow, boat, key, leaf, kite, rocket, pencil }

typedef SnapshotPlacement = ({int cell, int turns});

enum VisualSnapshotTier {
  starter(4, 3, 3, 2, 1),
  standard(5, 4, 5, 1, 2),
  advanced(6, 5, 7, 1, 3);

  const VisualSnapshotTier(
    this.rounds,
    this.side,
    this.objects,
    this.rotationStep,
    this.delaySeconds,
  );

  final int rounds;
  final int side;
  final int objects;
  final int rotationStep;
  final int delaySeconds;
}

final class VisualSnapshotScene {
  const VisualSnapshotScene._(this.side, this.rotationStep, this.targets);

  final int side;
  final int rotationStep;
  final Map<SnapshotObject, SnapshotPlacement> targets;
}

final class VisualSnapshotDeck {
  VisualSnapshotDeck({required int seed, required VisualSnapshotTier tier})
    : delay = Duration(seconds: tier.delaySeconds),
      scenes = _generate(seed, tier);

  const VisualSnapshotDeck.practice()
    : delay = const Duration(seconds: 1),
      scenes = const [
        VisualSnapshotScene._(3, 1, {
          SnapshotObject.arrow: (cell: 1, turns: 1),
          SnapshotObject.key: (cell: 7, turns: 3),
        }),
      ];

  static const gameId = 'MEM17';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final Duration delay;
  final List<VisualSnapshotScene> scenes;

  static List<VisualSnapshotScene> _generate(
    int seed,
    VisualSnapshotTier tier,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List<VisualSnapshotScene>.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _scene(random, tier),
    ]);
  }

  static VisualSnapshotScene _scene(
    SeededRandom random,
    VisualSnapshotTier tier,
  ) {
    final objects = [...SnapshotObject.values];
    final cells = List.generate(tier.side * tier.side, (index) => index);
    final angles = [
      for (var angle = 0; angle < 4; angle += tier.rotationStep) angle,
    ];
    random.shuffle(objects);
    random.shuffle(cells);
    random.shuffle(angles);
    return VisualSnapshotScene._(
      tier.side,
      tier.rotationStep,
      Map.unmodifiable({
        for (var index = 0; index < tier.objects; index++)
          objects[index]: (
            cell: cells[index],
            turns: index < angles.length
                ? angles[index]
                : angles[random.next(angles.length)],
          ),
      }),
    );
  }
}

enum VisualSnapshotPhase { study, delay, build, review }

final class VisualSnapshotRun implements RoundRun {
  VisualSnapshotRun(this.deck);

  static const scoreVersion = 1;
  static const hideAction = '!';
  static const beginAction = '?';
  static const gradeAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final VisualSnapshotDeck deck;
  final _placed = <SnapshotObject, SnapshotPlacement>{};
  var _hits = 0;
  var _round = 0;
  var _phase = VisualSnapshotPhase.study;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.scenes.length;
  @override
  bool get reviewing => phase == VisualSnapshotPhase.review;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && roundHits == scene.targets.length;
  @override
  int get points => (100 * hits / opportunities).round();

  VisualSnapshotPhase get phase => _phase;
  VisualSnapshotScene get scene => deck.scenes[round];
  Map<SnapshotObject, SnapshotPlacement> get placed =>
      Map.unmodifiable(_placed);
  List<SnapshotObject> get tray {
    final objects = scene.targets.keys.toList();
    objects.sort((first, second) => first.index.compareTo(second.index));
    return objects;
  }

  int get hits => _hits;
  int get opportunities =>
      deck.scenes.fold(0, (total, value) => total + value.targets.length);
  int get roundHits => _placed.entries
      .where((entry) => entry.value == scene.targets[entry.key])
      .length;

  static String place(SnapshotObject object, int cell, int turns) =>
      '${object.index}${cell.toRadixString(36)}$turns';

  @override
  bool canApply(String action) => switch (phase) {
    VisualSnapshotPhase.study => action == hideAction,
    VisualSnapshotPhase.delay => action == beginAction,
    VisualSnapshotPhase.review => action == advanceAction && !complete,
    VisualSnapshotPhase.build when action == gradeAction =>
      _placed.length == scene.targets.length,
    VisualSnapshotPhase.build => _placement(action) != null,
  };

  ({SnapshotObject object, SnapshotPlacement placement})? _placement(
    String action,
  ) {
    if (action.length != 3) return null;
    final piece = int.tryParse(action[0]);
    final cell = int.tryParse(action[1], radix: 36);
    final angle = int.tryParse(action[2]);
    if (piece == null ||
        piece < 0 ||
        piece >= SnapshotObject.values.length ||
        cell == null ||
        cell < 0 ||
        cell >= scene.side * scene.side ||
        angle == null ||
        angle < 0 ||
        angle >= 4 ||
        angle % scene.rotationStep != 0) {
      return null;
    }
    final object = SnapshotObject.values[piece];
    final placement = (cell: cell, turns: angle);
    if (action != place(object, cell, angle) ||
        !scene.targets.containsKey(object) ||
        _placed[object] == placement ||
        _placed.entries.any(
          (entry) => entry.key != object && entry.value.cell == cell,
        )) {
      return null;
    }
    return (object: object, placement: placement);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case hideAction:
        _phase = VisualSnapshotPhase.delay;
      case beginAction:
        _phase = VisualSnapshotPhase.build;
      case gradeAction:
        _hits += roundHits;
        _phase = VisualSnapshotPhase.review;
      case advanceAction:
        _placed.clear();
        _round++;
        _phase = VisualSnapshotPhase.study;
      default:
        final change = _placement(action)!;
        _placed[change.object] = change.placement;
    }
    return true;
  }
}
