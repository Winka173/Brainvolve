import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum RecallFamily { cup, boat, lantern, kite, leaf, fish, car, cap }

enum RecallMark { bars, dots, chevron }

final class RecallObject {
  const RecallObject(this.family, this.mark);

  final RecallFamily family;
  final RecallMark mark;
  int get id => family.index * RecallMark.values.length + mark.index;
}

enum ObjectRecallTier {
  starter(5, 3, 6, 1, 1),
  standard(6, 4, 9, 3, 2),
  advanced(7, 5, 12, 5, 3);

  const ObjectRecallTier(
    this.rounds,
    this.targets,
    this.options,
    this.nearMatches,
    this.delaySeconds,
  );

  final int rounds;
  final int targets;
  final int options;
  final int nearMatches;
  final int delaySeconds;
}

final class ObjectRecallPuzzle {
  ObjectRecallPuzzle._(List<RecallObject> study, List<RecallObject> tray)
    : targets = List.unmodifiable(study),
      options = List.unmodifiable(tray),
      _targetIds = Set.unmodifiable(study.map((item) => item.id));

  final List<RecallObject> targets;
  final List<RecallObject> options;
  final Set<int> _targetIds;

  bool contains(RecallObject item) => _targetIds.contains(item.id);
}

final class ObjectRecallDeck {
  ObjectRecallDeck({required int seed, required ObjectRecallTier tier})
    : delay = Duration(seconds: tier.delaySeconds),
      puzzles = _generate(seed, tier);

  ObjectRecallDeck.practice()
    : delay = const Duration(seconds: 1),
      puzzles = List.unmodifiable([
        ObjectRecallPuzzle._(
          const [
            RecallObject(RecallFamily.lantern, RecallMark.bars),
            RecallObject(RecallFamily.boat, RecallMark.dots),
          ],
          const [
            RecallObject(RecallFamily.boat, RecallMark.dots),
            RecallObject(RecallFamily.kite, RecallMark.chevron),
            RecallObject(RecallFamily.lantern, RecallMark.chevron),
            RecallObject(RecallFamily.lantern, RecallMark.bars),
          ],
        ),
      ]);

  static const gameId = 'MEM04';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final Duration delay;
  final List<ObjectRecallPuzzle> puzzles;

  static List<ObjectRecallPuzzle> _generate(int seed, ObjectRecallTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _round(random, tier),
    ]);
  }

  static ObjectRecallPuzzle _round(SeededRandom random, ObjectRecallTier tier) {
    final families = [...RecallFamily.values];
    final marks = RecallMark.values;
    random.shuffle(families);
    final targets = [
      for (final family in families.take(tier.targets))
        RecallObject(family, marks[random.next(marks.length)]),
    ];
    final alternatives = [
      for (final family in families.skip(tier.targets))
        for (final mark in marks) RecallObject(family, mark),
    ];
    random.shuffle(alternatives);
    final options = [
      ...targets,
      for (final item in targets.take(tier.nearMatches))
        RecallObject(
          item.family,
          marks[(item.mark.index + 1 + random.next(marks.length - 1)) %
              marks.length],
        ),
      ...alternatives.take(tier.options - tier.targets - tier.nearMatches),
    ];
    random.shuffle(options);
    return ObjectRecallPuzzle._(targets, options);
  }
}

enum ObjectRecallPhase { study, delay, recognition, review }

final class ObjectRecallRun implements RoundRun {
  ObjectRecallRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const hideAction = 'h';
  static const revealAction = 'r';
  static const submitAction = 's';

  final ObjectRecallDeck deck;
  final _selected = <int>{};
  var _phase = ObjectRecallPhase.study;
  var _round = 0;
  var _hits = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => phase == ObjectRecallPhase.review;
  @override
  bool get correct => reviewing && roundHits == puzzle.targets.length;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * hits / opportunities).round();

  ObjectRecallPhase get phase => _phase;
  ObjectRecallPuzzle get puzzle => deck.puzzles[round];
  Set<int> get selected => Set.unmodifiable(_selected);
  int get hits => _hits;
  int get roundHits =>
      _selected.where((index) => puzzle.contains(puzzle.options[index])).length;
  int get opportunities =>
      deck.puzzles.fold(0, (sum, round) => sum + round.targets.length);

  @override
  bool canApply(String action) => switch (phase) {
    ObjectRecallPhase.study => action == hideAction,
    ObjectRecallPhase.delay => action == revealAction,
    ObjectRecallPhase.recognition =>
      action == submitAction
          ? _selected.length == puzzle.targets.length
          : _canToggle(action),
    ObjectRecallPhase.review => action == advanceAction && !complete,
  };

  bool _canToggle(String action) {
    final index = int.tryParse(action, radix: 16);
    return index != null &&
        index >= 0 &&
        index < puzzle.options.length &&
        action == index.toRadixString(16) &&
        (_selected.contains(index) || _selected.length < puzzle.targets.length);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case hideAction:
        _phase = ObjectRecallPhase.delay;
      case revealAction:
        _phase = ObjectRecallPhase.recognition;
      case submitAction:
        _hits += roundHits;
        _phase = ObjectRecallPhase.review;
      case advanceAction:
        _round++;
        _selected.clear();
        _phase = ObjectRecallPhase.study;
      default:
        final slot = int.parse(action, radix: 16);
        if (!_selected.remove(slot)) _selected.add(slot);
    }
    return true;
  }
}
