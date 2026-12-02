import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum PlacementClueKind { earlier, justBefore, beside, apart, between, edge }

const _orderingClues = [
  PlacementClueKind.earlier,
  PlacementClueKind.justBefore,
  PlacementClueKind.beside,
];

final class PlacementClue {
  const PlacementClue(this.kind, this.first, [this.second, this.third]);

  final PlacementClueKind kind;
  final int first;
  final int? second;
  final int? third;

  bool matches(List<int> positions) {
    final a = positions[first];
    final b = second == null ? -1 : positions[second!];
    final c = third == null ? -1 : positions[third!];
    return switch (kind) {
      PlacementClueKind.earlier => a < b,
      PlacementClueKind.justBefore => a + 1 == b,
      PlacementClueKind.beside => (a - b).abs() == 1,
      PlacementClueKind.apart => (a - b).abs() >= 2,
      PlacementClueKind.between => (b < a && a < c) || (c < a && a < b),
      PlacementClueKind.edge => a == 0 || a == positions.length - 1,
    };
  }
}

enum ConstraintPuzzleTier {
  starter(4, 4, [..._orderingClues, PlacementClueKind.edge]),
  standard(5, 5, [..._orderingClues, PlacementClueKind.apart]),
  advanced(6, 6, [
    ..._orderingClues,
    PlacementClueKind.apart,
    PlacementClueKind.between,
  ]);

  const ConstraintPuzzleTier(this.rounds, this.items, this.kinds);

  final int rounds;
  final int items;
  final List<PlacementClueKind> kinds;
}

final class ConstraintPuzzle {
  const ConstraintPuzzle._(this.clues, this.positions);

  final List<PlacementClue> clues;
  final List<int> positions;

  static final _possibilities = {
    for (final count in [4, 5, 6]) count: _permutations(count),
  };

  static List<List<int>> _permutations(int count) {
    final result = <List<int>>[];
    void append(List<int> known, Set<int> unused) {
      if (unused.isEmpty) {
        result.add(List.unmodifiable(known));
        return;
      }
      for (final slot in unused) {
        append([...known, slot], {...unused}..remove(slot));
      }
    }

    append(const [], {for (var slot = 0; slot < count; slot++) slot});
    return List.unmodifiable(result);
  }
}

final class ConstraintPuzzleDeck {
  ConstraintPuzzleDeck({required int seed, required ConstraintPuzzleTier tier})
    : puzzles = _generate(seed, tier);

  const ConstraintPuzzleDeck.practice()
    : puzzles = const [
        ConstraintPuzzle._(
          [
            PlacementClue(PlacementClueKind.justBefore, 1, 0),
            PlacementClue(PlacementClueKind.justBefore, 0, 2),
            PlacementClue(PlacementClueKind.earlier, 2, 3),
          ],
          [1, 0, 2, 3],
        ),
      ];

  static const gameId = 'LOG07';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<ConstraintPuzzle> puzzles;

  static List<ConstraintPuzzle> _generate(int seed, ConstraintPuzzleTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List<ConstraintPuzzle>.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _puzzle(random, tier),
    ]);
  }

  static ConstraintPuzzle _puzzle(
    SeededRandom random,
    ConstraintPuzzleTier tier,
  ) {
    final all = ConstraintPuzzle._possibilities[tier.items]!;
    final solution = all[random.next(all.length)];
    final library = _library(tier, solution);
    random.shuffle(library);
    var remaining = all;
    final clauses = <PlacementClue>[];
    final emphasized = tier == ConstraintPuzzleTier.advanced
        ? [PlacementClueKind.between, PlacementClueKind.apart]
        : [PlacementClueKind.beside];
    final requiredClues = <PlacementClue>{};
    for (final kind in emphasized) {
      final first = library.firstWhere((clue) => clue.kind == kind);
      requiredClues.add(first);
      clauses.add(first);
      library.remove(first);
      remaining = remaining.where(first.matches).toList();
    }
    while (remaining.length > 1) {
      final goal = (remaining.length / 2).ceil();
      var bestDistance = remaining.length;
      PlacementClue? best;
      for (final option in library) {
        final survivors = remaining.where(option.matches).length;
        if (survivors == remaining.length) continue;
        final distance = (goal - survivors).abs();
        if (distance < bestDistance) {
          bestDistance = distance;
          best = option;
        }
        if (distance == 0) break;
      }
      if (best == null) {
        throw StateError('No clue separates the remaining arrangements.');
      }
      remaining = remaining.where(best.matches).toList();
      clauses.add(best);
      library.remove(best);
    }
    // Keep the tier's required clue types and remove other implied clues.
    for (final clue in clauses.reversed.toList()) {
      if (requiredClues.contains(clue)) continue;
      final others = clauses.where((other) => other != clue).toList();
      if (all
              .where(
                (candidate) => others.every((item) => item.matches(candidate)),
              )
              .take(2)
              .length ==
          1) {
        clauses.remove(clue);
      }
    }
    random.shuffle(clauses);
    return ConstraintPuzzle._(List.unmodifiable(clauses), solution);
  }

  static List<PlacementClue> _library(
    ConstraintPuzzleTier tier,
    List<int> solution,
  ) {
    final available = <PlacementClue>[];
    void add(PlacementClue clue) {
      if (clue.matches(solution)) available.add(clue);
    }

    for (final kind in tier.kinds) {
      for (var a = 0; a < tier.items; a++) {
        if (kind == PlacementClueKind.edge) {
          add(PlacementClue(kind, a));
          continue;
        }
        for (var b = 0; b < tier.items; b++) {
          if (b == a) continue;
          switch (kind) {
            case PlacementClueKind.between:
              for (var c = b + 1; c < tier.items; c++) {
                if (c != a) add(PlacementClue(kind, a, b, c));
              }
            case PlacementClueKind.beside || PlacementClueKind.apart:
              if (a < b) add(PlacementClue(kind, a, b));
            default:
              add(PlacementClue(kind, a, b));
          }
        }
      }
    }
    return available;
  }
}

final class ConstraintPuzzleRun implements RoundRun {
  ConstraintPuzzleRun(this.deck);

  static const scoreVersion = 1;
  static const gradeAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final ConstraintPuzzleDeck deck;
  final _placed = <int, int>{};
  var _hits = 0;
  var _round = 0;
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
  bool get correct => reviewing && roundHits == puzzle.positions.length;
  @override
  int get points => (100 * hits / opportunities).round();

  ConstraintPuzzle get puzzle => deck.puzzles[_round];
  Map<int, int> get placed => Map.unmodifiable(_placed);
  int get hits => _hits;
  int get opportunities =>
      deck.puzzles.fold(0, (total, item) => total + item.positions.length);
  int get roundHits => _placed.entries
      .where((item) => item.value == puzzle.positions[item.key])
      .length;

  static String place(int item, int slot) => '$item$slot';

  (int, int)? _move(String action) {
    if (action.length != 2) return null;
    final item = int.tryParse(action[0]);
    final slot = int.tryParse(action[1]);
    final count = puzzle.positions.length;
    if (item == null ||
        item < 0 ||
        item >= count ||
        slot == null ||
        slot < 0 ||
        slot >= count ||
        place(item, slot) != action ||
        _placed[item] == slot) {
      return null;
    }
    return (item, slot);
  }

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == gradeAction) return _placed.length == puzzle.positions.length;
    return _move(action) != null;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _placed.clear();
      case gradeAction:
        _hits += roundHits;
        _reviewing = true;
      default:
        final (item, slot) = _move(action)!;
        final replaced = _placed.entries
            .where((entry) => entry.value == slot)
            .firstOrNull;
        if (replaced != null) {
          final previous = _placed[item];
          if (previous == null) {
            _placed.remove(replaced.key);
          } else {
            _placed[replaced.key] = previous;
          }
        }
        _placed[item] = slot;
    }
    return true;
  }
}
