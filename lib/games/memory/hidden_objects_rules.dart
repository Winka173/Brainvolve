import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'object_recall_rules.dart';

enum HiddenObjectsTier {
  starter(4, 3, 3, 3, 1),
  standard(5, 4, 4, 3, 2),
  advanced(6, 5, 6, 4, 3);

  const HiddenObjectsTier(
    this.rounds,
    this.side,
    this.objects,
    this.minRows,
    this.delaySeconds,
  );

  final int rounds;
  final int side;
  final int objects;
  final int minRows;
  final int delaySeconds;
}

final class HiddenObjectPlacement {
  const HiddenObjectPlacement(this.object, this.cell);

  final RecallObject object;
  final int cell;
}

final class HiddenObjectsPuzzle {
  HiddenObjectsPuzzle._(
    this.side,
    List<HiddenObjectPlacement> study,
    List<HiddenObjectPlacement> query,
  ) : study = List.unmodifiable(study),
      query = List.unmodifiable(query);

  final int side;
  final List<HiddenObjectPlacement> study;
  final List<HiddenObjectPlacement> query;
}

final class HiddenObjectsDeck {
  HiddenObjectsDeck({required int seed, required HiddenObjectsTier tier})
    : delay = Duration(seconds: tier.delaySeconds),
      puzzles = _generate(seed, tier);

  HiddenObjectsDeck.practice()
    : delay = const Duration(seconds: 1),
      puzzles = List.unmodifiable([_practice()]);

  static const gameId = 'MEM10';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final Duration delay;
  final List<HiddenObjectsPuzzle> puzzles;

  static HiddenObjectsPuzzle _practice() {
    const boat = HiddenObjectPlacement(
      RecallObject(RecallFamily.boat, RecallMark.dots),
      1,
    );
    const cup = HiddenObjectPlacement(
      RecallObject(RecallFamily.cup, RecallMark.bars),
      5,
    );
    return HiddenObjectsPuzzle._(3, const [boat, cup], const [cup, boat]);
  }

  static List<HiddenObjectsPuzzle> _generate(int seed, HiddenObjectsTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var index = 0; index < tier.rounds; index++) _round(random, tier),
    ]);
  }

  static HiddenObjectsPuzzle _round(
    SeededRandom random,
    HiddenObjectsTier tier,
  ) {
    final families = [...RecallFamily.values];
    final rows = List.generate(tier.side, (row) => row);
    random.shuffle(families);
    random.shuffle(rows);
    final cells = {
      for (final row in rows.take(tier.minRows))
        row * tier.side + random.next(tier.side),
    };
    final unused = [
      for (var cell = 0; cell < tier.side * tier.side; cell++)
        if (!cells.contains(cell)) cell,
    ];
    random.shuffle(unused);
    final positions = [...cells, ...unused.take(tier.objects - cells.length)];
    random.shuffle(positions);
    final study = [
      for (final (index, cell) in positions.indexed)
        HiddenObjectPlacement(
          RecallObject(
            families[index],
            RecallMark.values[random.next(RecallMark.values.length)],
          ),
          cell,
        ),
    ];
    final query = [...study];
    random.shuffle(query);
    return HiddenObjectsPuzzle._(tier.side, study, query);
  }
}

enum HiddenObjectsPhase { study, delay, recall, review }

final class HiddenObjectsRun implements RoundRun {
  HiddenObjectsRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const hideAction = 'H';
  static const revealAction = 'R';
  static const undoAction = 'U';
  static const gradeAction = 'S';

  final HiddenObjectsDeck deck;
  final _selected = <int>[];
  var _phase = HiddenObjectsPhase.study;
  var _round = 0;
  var _hits = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => phase == HiddenObjectsPhase.review;
  @override
  bool get correct => reviewing && roundHits == puzzle.query.length;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * hits / opportunities).round();

  HiddenObjectsPhase get phase => _phase;
  HiddenObjectsPuzzle get puzzle => deck.puzzles[round];
  int get count => _selected.length;
  bool get answeredAll => count == puzzle.query.length;
  HiddenObjectPlacement get current =>
      puzzle.query[count.clamp(0, puzzle.query.length - 1)];
  List<int> get selected => List.unmodifiable(_selected);
  int get hits => _hits;
  int get opportunities =>
      deck.puzzles.fold(0, (sum, board) => sum + board.query.length);
  int get roundHits => _selected.indexed
      .where((entry) => entry.$2 == puzzle.query[entry.$1].cell)
      .length;

  @override
  bool canApply(String action) => switch (phase) {
    HiddenObjectsPhase.study => action == hideAction,
    HiddenObjectsPhase.delay => action == revealAction,
    HiddenObjectsPhase.review => action == advanceAction && !complete,
    HiddenObjectsPhase.recall when action == gradeAction => answeredAll,
    HiddenObjectsPhase.recall when action == undoAction => _selected.isNotEmpty,
    HiddenObjectsPhase.recall => _canAssign(action),
  };

  bool _canAssign(String action) {
    final cell = int.tryParse(action, radix: 36);
    return !answeredAll &&
        action.length == 1 &&
        cell != null &&
        cell >= 0 &&
        cell < puzzle.side * puzzle.side &&
        action == cell.toRadixString(36) &&
        !_selected.contains(cell);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case hideAction:
        _phase = HiddenObjectsPhase.delay;
      case revealAction:
        _phase = HiddenObjectsPhase.recall;
      case undoAction:
        _selected.removeLast();
      case gradeAction:
        _hits += roundHits;
        _phase = HiddenObjectsPhase.review;
      case advanceAction:
        _selected.clear();
        _round++;
        _phase = HiddenObjectsPhase.study;
      default:
        _selected.add(int.parse(action, radix: 36));
    }
    return true;
  }
}
