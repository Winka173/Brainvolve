import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'object_recall_rules.dart';

enum SceneAttribute { quantity, mark, setting }

enum SceneQuantity { one, two, three }

enum SceneSetting { plain, tray, shelf }

final class SceneObject {
  const SceneObject(this.object, this.quantity, this.setting);

  final RecallObject object;
  final SceneQuantity quantity;
  final SceneSetting setting;

  int value(SceneAttribute attribute) => switch (attribute) {
    SceneAttribute.quantity => quantity.index,
    SceneAttribute.mark => object.mark.index,
    SceneAttribute.setting => setting.index,
  };
}

enum FlashMemoryTier {
  starter(5, 3, 5700, [SceneAttribute.quantity, SceneAttribute.mark]),
  standard(6, 4, 4800, SceneAttribute.values),
  advanced(8, 5, 4200, SceneAttribute.values);

  const FlashMemoryTier(
    this.rounds,
    this.count,
    this.exposureMs,
    this.attributes,
  );

  final int rounds;
  final int count;
  final int exposureMs;
  final List<SceneAttribute> attributes;
}

final class FlashMemoryPuzzle implements ChoiceQuestion {
  const FlashMemoryPuzzle._(
    this.scene,
    this.focus,
    this.attribute,
    this.options,
  );

  final List<SceneObject> scene;
  final SceneObject focus;
  final SceneAttribute attribute;
  final List<int> options;

  @override
  int get optionCount => options.length;

  @override
  int get answerIndex => options.indexOf(focus.value(attribute));
}

final class FlashMemoryDeck {
  FlashMemoryDeck({required int seed, required FlashMemoryTier tier})
    : exposure = Duration(milliseconds: tier.exposureMs),
      puzzles = _generate(seed, tier);

  const FlashMemoryDeck.practice()
    : exposure = const Duration(seconds: 7),
      puzzles = const [
        FlashMemoryPuzzle._(
          [
            _practiceFocus,
            SceneObject(
              RecallObject(RecallFamily.fish, RecallMark.chevron),
              SceneQuantity.one,
              SceneSetting.shelf,
            ),
            SceneObject(
              RecallObject(RecallFamily.leaf, RecallMark.bars),
              SceneQuantity.three,
              SceneSetting.plain,
            ),
          ],
          _practiceFocus,
          SceneAttribute.quantity,
          [2, 0, 1],
        ),
      ];

  static const _practiceFocus = SceneObject(
    RecallObject(RecallFamily.cup, RecallMark.dots),
    SceneQuantity.two,
    SceneSetting.tray,
  );

  static const gameId = 'MEM11';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final Duration exposure;
  final List<FlashMemoryPuzzle> puzzles;

  static List<FlashMemoryPuzzle> _generate(int seed, FlashMemoryTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final families = [...RecallFamily.values];
    final offset = random.next(tier.attributes.length);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _scene(
          random,
          families,
          tier,
          tier.attributes[(round + offset) % tier.attributes.length],
        ),
    ]);
  }

  static FlashMemoryPuzzle _scene(
    SeededRandom random,
    List<RecallFamily> families,
    FlashMemoryTier tier,
    SceneAttribute attribute,
  ) {
    random.shuffle(families);
    final scene = [
      for (final family in families.take(tier.count))
        SceneObject(
          RecallObject(family, RecallMark.values[random.next(3)]),
          SceneQuantity.values[random.next(3)],
          SceneSetting.values[random.next(3)],
        ),
    ];
    final options = [0, 1, 2];
    random.shuffle(options);
    return FlashMemoryPuzzle._(
      List.unmodifiable(scene),
      scene[random.next(scene.length)],
      attribute,
      List.unmodifiable(options),
    );
  }
}

final class FlashMemoryRun extends ChoiceRun<FlashMemoryPuzzle> {
  FlashMemoryRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const hideAction = 'h';

  final FlashMemoryDeck deck;
  bool _showing = true;
  bool get showing => _showing;

  @override
  bool canApply(String action) =>
      _showing ? action == hideAction : super.canApply(action);

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    if (_showing) {
      _showing = false;
      return true;
    }
    final applied = super.apply(action);
    if (applied && action == advanceAction) _showing = true;
    return applied;
  }
}
