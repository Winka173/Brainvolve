import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'cube_counting_rules.dart';

enum ProjectionView { front, right, top, back, left }

enum PerspectiveMatchTier {
  starter(6, 3, 3, CubeCountingTier.starter),
  standard(8, 4, 4, CubeCountingTier.standard),
  advanced(10, 5, 5, CubeCountingTier.advanced);

  const PerspectiveMatchTier(
    this.rounds,
    this.choices,
    this.views,
    this.source,
  );
  final int rounds;
  final int choices;
  final int views;
  final CubeCountingTier source;
}

final class PerspectiveProjection {
  PerspectiveProjection(this.size, Iterable<int> visible)
    : visible = Set.unmodifiable(visible.toList()..sort());

  final int size;
  final Set<int> visible;
  late final String signature = visible.join(',');

  factory PerspectiveProjection.of(
    CubeCountingPuzzle object,
    ProjectionView view,
  ) {
    final edge = object.height > object.side ? object.height : object.side;
    final result = <int>{};
    for (final (index, height) in object.heights.indexed) {
      if (height <= 0) continue;
      final row = index ~/ object.side;
      final column = index % object.side;
      if (view == ProjectionView.top) {
        result.add(row * edge + column);
        continue;
      }
      final lateral = switch (view) {
        ProjectionView.front => column,
        ProjectionView.right => object.side - 1 - row,
        ProjectionView.back => object.side - 1 - column,
        ProjectionView.left => row,
        ProjectionView.top => throw StateError('Top uses the ground plane.'),
      };
      for (var z = 0; z < height; z++) {
        result.add((edge - 1 - z) * edge + lateral);
      }
    }
    return PerspectiveProjection(edge, result);
  }
}

final class PerspectiveMatchPuzzle implements ChoiceQuestion {
  PerspectiveMatchPuzzle(
    this.object,
    this.view,
    Iterable<PerspectiveProjection> options,
  ) : options = List.unmodifiable(options);

  final CubeCountingPuzzle object;
  final ProjectionView view;
  final List<PerspectiveProjection> options;
  late final PerspectiveProjection solution = PerspectiveProjection.of(
    object,
    view,
  );

  @override
  late final int answerIndex = options.indexWhere(
    (option) => option.signature == solution.signature,
  );
  @override
  int get optionCount => options.length;
}

final class PerspectiveMatchDeck {
  PerspectiveMatchDeck({required int seed, required PerspectiveMatchTier tier})
    : puzzles = _generate(seed, tier);

  PerspectiveMatchDeck.practice()
    : puzzles = List.unmodifiable([
        _build(
          CubeCountingPuzzle.practice,
          ProjectionView.front,
          3,
          SeededRandom(61),
        ),
        _build(
          CubeCountingPuzzle.practice,
          ProjectionView.top,
          3,
          SeededRandom(71),
        ),
      ]);

  static const gameId = 'SPA07';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<PerspectiveMatchPuzzle> puzzles;

  static List<PerspectiveMatchPuzzle> _generate(
    int seed,
    PerspectiveMatchTier tier,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final views = [
      for (var round = 0; round < tier.rounds; round++)
        ProjectionView.values[round % tier.views],
    ];
    random.shuffle(views);
    final objects = CubeCountingDeck(
      seed: 1 + random.next(maxSeed),
      tier: tier.source,
    ).puzzles;
    return List.unmodifiable([
      for (final (index, view) in views.indexed)
        _build(objects[index], view, tier.choices, random),
    ]);
  }

  static PerspectiveMatchPuzzle _build(
    CubeCountingPuzzle object,
    ProjectionView view,
    int choiceCount,
    SeededRandom random,
  ) {
    final correct = PerspectiveProjection.of(object, view);
    final options = [correct];
    final seen = {correct.signature};
    void add(PerspectiveProjection proposed) {
      if (options.length < choiceCount && seen.add(proposed.signature)) {
        options.add(proposed);
      }
    }

    final edge = correct.size;
    if (view == ProjectionView.top) {
      final turns = [1, 2, 3];
      random.shuffle(turns);
      for (final turn in turns) {
        add(
          PerspectiveProjection(
            edge,
            correct.visible.map((cell) {
              final position = object.rotatedIndex(
                cell ~/ edge,
                cell % edge,
                turn,
              );
              return position ~/ object.side * edge + position % object.side;
            }),
          ),
        );
      }
    } else {
      final sides = ProjectionView.values
          .where((angle) => angle != view && angle != ProjectionView.top)
          .toList();
      random.shuffle(sides);
      for (final direction in sides) {
        add(PerspectiveProjection.of(object, direction));
      }
    }
    final span = view == ProjectionView.top
        ? object.side * object.side
        : object.side;
    final candidates = List.generate(span, (index) => index);
    random.shuffle(candidates);
    for (final cell in candidates) {
      if (options.length == choiceCount) break;
      if (view == ProjectionView.top) {
        final marks = {...correct.visible};
        final position = cell ~/ object.side * edge + cell % object.side;
        if (!marks.remove(position)) marks.add(position);
        if (marks.isNotEmpty) add(PerspectiveProjection(edge, marks));
      } else {
        final column = cell;
        final height = correct.visible
            .where((tile) => tile % edge == column)
            .length;
        final changed = height == edge ? height - 1 : height + 1;
        final marks = {
          ...correct.visible.where((tile) => tile % edge != column),
          for (var z = 0; z < changed; z++) (edge - 1 - z) * edge + column,
        };
        add(PerspectiveProjection(edge, marks));
      }
    }
    random.shuffle(options);
    return PerspectiveMatchPuzzle(object, view, options);
  }
}

final class PerspectiveMatchRun extends ChoiceRun<PerspectiveMatchPuzzle> {
  PerspectiveMatchRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const rotateAction = 'r';
  static const inspectAction = 'h';

  final PerspectiveMatchDeck deck;
  var _turn = 0;
  var _heights = false;
  int get turn => _turn;
  bool get heights => _heights;

  @override
  bool canApply(String action) => switch (action) {
    rotateAction || inspectAction => !reviewing,
    _ => super.canApply(action),
  };

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case rotateAction:
        _turn = (turn + 1) % 4;
        return true;
      case inspectAction:
        _heights = !heights;
        return true;
      default:
        final changed = super.apply(action);
        if (changed && action == ChoiceRun.advanceAction) {
          _turn = 0;
          _heights = false;
        }
        return changed;
    }
  }
}
