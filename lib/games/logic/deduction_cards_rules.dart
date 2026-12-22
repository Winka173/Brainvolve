import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum DeductionTrait { shape, quantity, mark, border }

typedef DeductionCard = ({int shape, int quantity, int mark, int border});

enum DeductionRelation { equal, different, either }

final class DeductionClue {
  const DeductionClue(
    this.trait,
    this.value, {
    this.relation = DeductionRelation.equal,
    this.otherBorder,
  });

  final DeductionTrait trait;
  final int value;
  final DeductionRelation relation;
  final int? otherBorder;

  bool accepts(DeductionCard card) {
    final actual = switch (trait) {
      DeductionTrait.shape => card.shape,
      DeductionTrait.quantity => card.quantity,
      DeductionTrait.mark => card.mark,
      DeductionTrait.border => card.border,
    };
    return switch (relation) {
      DeductionRelation.equal => actual == value,
      DeductionRelation.different => actual != value,
      DeductionRelation.either => actual == value || card.border == otherBorder,
    };
  }
}

enum DeductionCardsTier {
  starter(4, [3, 2]),
  standard(5, [4, 2, 2]),
  advanced(6, [4, 3, 2, 2]);

  const DeductionCardsTier(this.rounds, this.eliminations);

  final int rounds;
  final List<int> eliminations;

  int get cards => 1 + eliminations.fold(0, (sum, count) => sum + count);
}

final class DeductionPuzzle {
  const DeductionPuzzle._(this.cards, this.clues, this.target);

  final List<DeductionCard> cards;
  final List<DeductionClue> clues;
  final DeductionCard target;

  List<int> remaining(int beforeClue) => [
    for (final (index, card) in cards.indexed)
      if (clues.take(beforeClue).every((clue) => clue.accepts(card))) index,
  ];
}

final class DeductionCardsDeck {
  DeductionCardsDeck({required int seed, required DeductionCardsTier tier})
    : puzzles = _generate(seed, tier);

  const DeductionCardsDeck.practice()
    : puzzles = const [
        DeductionPuzzle._(
          [
            (shape: 1, quantity: 1, mark: 0, border: 0),
            (shape: 0, quantity: 2, mark: 0, border: 0),
            (shape: 0, quantity: 1, mark: 0, border: 0),
            (shape: 2, quantity: 2, mark: 0, border: 0),
          ],
          [
            DeductionClue(DeductionTrait.shape, 0),
            DeductionClue(DeductionTrait.quantity, 1),
          ],
          (shape: 0, quantity: 1, mark: 0, border: 0),
        ),
      ];

  static const gameId = 'LOG11';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<DeductionPuzzle> puzzles;

  static List<DeductionPuzzle> _generate(int seed, DeductionCardsTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List<DeductionPuzzle>.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _puzzle(random, tier),
    ]);
  }

  static DeductionPuzzle _puzzle(SeededRandom random, DeductionCardsTier tier) {
    final marks = tier == DeductionCardsTier.starter ? 1 : 3;
    final borders = tier == DeductionCardsTier.advanced ? 2 : 1;
    final target = (
      shape: random.next(3),
      quantity: 1 + random.next(3),
      mark: random.next(marks),
      border: random.next(borders),
    );
    final clues = [
      if (tier == DeductionCardsTier.advanced)
        DeductionClue(
          DeductionTrait.shape,
          target.shape,
          relation: DeductionRelation.either,
          otherBorder: 1 - target.border,
        )
      else
        DeductionClue(DeductionTrait.shape, target.shape),
      DeductionClue(DeductionTrait.quantity, target.quantity),
      if (marks > 1) DeductionClue(DeductionTrait.mark, target.mark),
      if (borders > 1)
        DeductionClue(
          DeductionTrait.border,
          1 - target.border,
          relation: DeductionRelation.different,
        ),
    ];
    if (tier == DeductionCardsTier.standard && random.next(2) == 0) {
      final first = clues[0];
      clues[0] = clues[1];
      clues[1] = first;
    }
    final groups = List.generate(clues.length, (_) => <DeductionCard>[]);
    for (var shape = 0; shape < 3; shape++) {
      for (var quantity = 1; quantity <= 3; quantity++) {
        for (var mark = 0; mark < marks; mark++) {
          for (var border = 0; border < borders; border++) {
            final card = (
              shape: shape,
              quantity: quantity,
              mark: mark,
              border: border,
            );
            final failure = clues.indexWhere((clue) => !clue.accepts(card));
            if (failure != -1) groups[failure].add(card);
          }
        }
      }
    }
    final cards = <DeductionCard>[target];
    for (final (index, group) in groups.indexed) {
      random.shuffle(group);
      cards.addAll(group.take(tier.eliminations[index]));
    }
    random.shuffle(cards);
    return DeductionPuzzle._(
      List.unmodifiable(cards),
      List.unmodifiable(clues),
      target,
    );
  }
}

final class DeductionCardsRun implements RoundRun {
  DeductionCardsRun(this.deck);

  static const scoreVersion = 1;
  static const gradeAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final DeductionCardsDeck deck;
  final _selected = <int>{};
  var _round = 0;
  var _clue = 0;
  var _hits = 0;
  var _reviewing = false;
  final _marks = <bool>[];

  /// Whether every card was judged rightly, clue by clue, oldest first.
  List<bool> get clueMarks => List.unmodifiable(_marks);
  int get clueCount =>
      deck.puzzles.fold(0, (sum, puzzle) => sum + puzzle.clues.length);

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete =>
      reviewing &&
      round + 1 == roundCount &&
      clueIndex + 1 == puzzle.clues.length;
  @override
  bool get correct => reviewing && clueHits == available.length;
  @override
  int get points => (100 * hits / opportunities).round();

  DeductionPuzzle get puzzle => deck.puzzles[_round];
  int get clueIndex => _clue;
  DeductionClue get clue => puzzle.clues[clueIndex];
  List<int> get available => puzzle.remaining(clueIndex);
  Set<int> get selected => Set.unmodifiable(_selected);
  int get hits => _hits;
  int get opportunities => deck.puzzles.fold(
    0,
    (sum, puzzle) =>
        sum +
        puzzle.clues.indexed.fold(
          0,
          (count, item) => count + puzzle.remaining(item.$1).length,
        ),
  );
  int get clueHits => available
      .where(
        (item) => _selected.contains(item) != clue.accepts(puzzle.cards[item]),
      )
      .length;

  static String select(int card) => card.toRadixString(36);

  int? _card(String action) {
    final index = int.tryParse(action, radix: 36);
    return index != null &&
            index >= 0 &&
            select(index) == action &&
            available.contains(index)
        ? index
        : null;
  }

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == gradeAction) return _selected.isNotEmpty;
    return _card(action) != null;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case gradeAction:
        _hits += clueHits;
        _reviewing = true;
        _marks.add(correct);
      case advanceAction:
        _reviewing = false;
        _selected.clear();
        if (_clue + 1 == puzzle.clues.length) {
          _round++;
          _clue = 0;
        } else {
          _clue++;
        }
      default:
        final card = _card(action)!;
        if (!_selected.remove(card)) _selected.add(card);
    }
    return true;
  }
}
