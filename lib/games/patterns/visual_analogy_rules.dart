import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../spatial/shape_transformation_rules.dart';
import '../speed/color_rush_rules.dart' show RushCategory;

export '../spatial/shape_transformation_rules.dart'
    show GridShape, ShapeOperator;
export '../speed/color_rush_rules.dart' show RushCategory;

enum VisualAnalogyTier {
  starter(rounds: 8, cells: 5, reflections: false, recolour: false, choices: 3),
  standard(
    rounds: 10,
    cells: 5,
    reflections: true,
    recolour: false,
    choices: 4,
  ),
  advanced(rounds: 12, cells: 5, reflections: true, recolour: true, choices: 4);

  const VisualAnalogyTier({
    required this.rounds,
    required this.cells,
    required this.reflections,
    required this.recolour,
    required this.choices,
  });

  final int rounds;
  final int cells;

  /// Whether the relation may mirror the shape as well as turn it.
  final bool reflections;

  /// Whether the relation also changes the shape's colour.
  final bool recolour;
  final int choices;
}

/// The eight rotations and reflections, as operator sequences.
const dihedral = <List<ShapeOperator>>[
  [],
  [ShapeOperator.turnRight],
  [ShapeOperator.halfTurn],
  [ShapeOperator.turnLeft],
  [ShapeOperator.flipAcross],
  [ShapeOperator.flipAcross, ShapeOperator.turnRight],
  [ShapeOperator.flipAcross, ShapeOperator.halfTurn],
  [ShapeOperator.flipAcross, ShapeOperator.turnLeft],
];

/// A shape drawn in one colour.
typedef Figure = ({GridShape shape, RushCategory colour});

String figureKey(Figure figure) =>
    '${figure.shape.signature}/${figure.colour.index}';

final class VisualAnalogyPuzzle implements ChoiceQuestion {
  VisualAnalogyPuzzle(this.a, this.b, this.c, Iterable<Figure> choices)
    : choices = List.unmodifiable(choices);

  /// A is to B as C is to the answer.
  final Figure a;
  final Figure b;
  final Figure c;
  final List<Figure> choices;

  /// The rotation or reflection that takes A to B; unique as A is asymmetric.
  List<ShapeOperator> get relation => dihedral.firstWhere(
    (element) => a.shape.applyAll(element).signature == b.shape.signature,
  );

  Figure get answer => (
    shape: c.shape.applyAll(relation),
    colour: c.colour == a.colour ? b.colour : c.colour,
  );

  @override
  int get answerIndex =>
      choices.indexWhere((choice) => figureKey(choice) == figureKey(answer));
  @override
  int get optionCount => choices.length;
}

final class VisualAnalogyDeck {
  VisualAnalogyDeck({required int seed, required VisualAnalogyTier tier})
    : puzzles = _generate(seed, tier);

  VisualAnalogyDeck.practice() : puzzles = List.unmodifiable([_practice()]);

  static const gameId = 'PAT10';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<VisualAnalogyPuzzle> puzzles;

  static VisualAnalogyPuzzle _practice() {
    const colour = RushCategory.greenTriangle;
    final a = GridShape(const [(0, 0), (1, 0), (2, 0), (2, 1)]);
    final c = GridShape(const [(0, 0), (0, 1), (0, 2), (1, 1)]);
    const turn = [ShapeOperator.halfTurn];
    return VisualAnalogyPuzzle(
      (shape: a, colour: colour),
      (shape: a.applyAll(turn), colour: colour),
      (shape: c, colour: colour),
      [
        (shape: c.applyAll(turn), colour: colour),
        (shape: c.apply(ShapeOperator.turnRight), colour: colour),
        (shape: a.applyAll(turn), colour: colour),
      ],
    );
  }

  static List<VisualAnalogyPuzzle> _generate(int seed, VisualAnalogyTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  static VisualAnalogyPuzzle _build(
    SeededRandom random,
    VisualAnalogyTier tier,
  ) {
    final elements = tier.reflections ? [1, 2, 3, 4, 5, 6, 7] : [1, 2, 3];
    while (true) {
      final element = dihedral[elements[random.next(elements.length)]];
      final aShape = ShapeTransformationDeck.asymmetric(random, tier.cells);
      final cShape = ShapeTransformationDeck.asymmetric(random, tier.cells);
      if (aShape.images.any((image) => image.signature == cShape.signature)) {
        continue;
      }
      final palette = [...RushCategory.values];
      random.shuffle(palette);
      final aColour = palette[0];
      final bColour = tier.recolour ? palette[1] : aColour;
      final a = (shape: aShape, colour: aColour);
      final b = (shape: aShape.applyAll(element), colour: bColour);
      final c = (shape: cShape, colour: aColour);
      final answer = (shape: cShape.applyAll(element), colour: bColour);
      final keys = {figureKey(answer)};
      final distractors = <Figure>[];
      void offer(Figure figure) {
        if (distractors.length < tier.choices - 1 &&
            keys.add(figureKey(figure))) {
          distractors.add(figure);
        }
      }

      // Plausible mistakes: the right colour change with a wrong turn or
      // mirror, the right shape without the colour change, and B copied.
      if (tier.recolour) offer((shape: answer.shape, colour: aColour));
      final wrong = [
        for (var i = 0; i < dihedral.length; i++)
          if (dihedral[i] != element) i,
      ];
      random.shuffle(wrong);
      for (final i in wrong) {
        offer((shape: cShape.applyAll(dihedral[i]), colour: bColour));
      }
      offer(b);
      if (distractors.length < tier.choices - 1) continue;
      final choices = [answer, ...distractors];
      random.shuffle(choices);
      final puzzle = VisualAnalogyPuzzle(a, b, c, choices);
      if (puzzle.answerIndex >= 0) return puzzle;
    }
  }
}

final class VisualAnalogyRun extends ChoiceRun<VisualAnalogyPuzzle> {
  VisualAnalogyRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  final VisualAnalogyDeck deck;
}
