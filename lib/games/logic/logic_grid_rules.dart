enum LogicTier {
  starter(3),
  standard(4),
  advanced(4);

  const LogicTier(this.count);

  final int count;
}

enum LogicGroup { person, house, pet }

enum LogicClueKind { same, different, before, beside }

typedef LogicItem = ({LogicGroup group, int index});
typedef LogicClue = ({LogicItem left, LogicClueKind kind, LogicItem right});
typedef LogicScore = ({
  int correctEntries,
  int totalEntries,
  int points,
  bool solved,
});

final class LogicPlacement {
  LogicPlacement({required Iterable<int> houses, required Iterable<int> pets})
    : houses = List.unmodifiable(houses),
      pets = List.unmodifiable(pets) {
    final count = this.houses.length;
    if ((count != 3 && count != 4) ||
        !_isPermutation(this.houses, count) ||
        !_isPermutation(this.pets, count)) {
      throw ArgumentError('Each person needs a distinct house and pet.');
    }
  }

  const LogicPlacement._(this.houses, this.pets);

  final List<int> houses;
  final List<int> pets;

  int houseOf(LogicItem item) => switch (item.group) {
    LogicGroup.person => houses[item.index],
    LogicGroup.house => item.index,
    LogicGroup.pet => houses[pets.indexOf(item.index)],
  };

  bool satisfies(LogicClue clue) {
    final left = houseOf(clue.left);
    final right = houseOf(clue.right);
    return switch (clue.kind) {
      LogicClueKind.same => left == right,
      LogicClueKind.different => left != right,
      LogicClueKind.before => left < right,
      LogicClueKind.beside => (left - right).abs() == 1,
    };
  }

  static bool _isPermutation(List<int> values, int count) =>
      values.length == count &&
      values.every((value) => value >= 0 && value < count) &&
      values.toSet().length == count;
}

final class LogicGridSolver {
  static final _assignments = {
    for (final count in [3, 4]) count: _enumerate(count),
  };

  static Iterable<LogicPlacement> solve({
    required int count,
    required Iterable<LogicClue> clues,
  }) => _assignments[count]!.where(
    (candidate) => clues.every(candidate.satisfies),
  );

  static List<LogicPlacement> _enumerate(int count) {
    final orders = <List<int>>[];
    void visit(List<int> prefix) {
      if (prefix.length == count) {
        orders.add(List.unmodifiable(prefix));
        return;
      }
      for (var index = 0; index < count; index++) {
        if (!prefix.contains(index)) visit([...prefix, index]);
      }
    }

    visit([]);
    return [
      for (final houses in orders)
        for (final pets in orders) LogicPlacement._(houses, pets),
    ];
  }
}

final class LogicPuzzle {
  const LogicPuzzle._(this.tier, this.clues, this.solution);

  static const gameId = 'LOG01';
  static const generatorVersion = 1;
  static const scoreVersion = 1;
  static const maxSeed = 2147483646;

  factory LogicPuzzle.generate({required int seed, required LogicTier tier}) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = _LogicRandom(seed);
    final count = tier.count;
    final inputs = LogicGridSolver._assignments[count]!;
    final target = _target(tier, random);
    final deck = _pool(count, target, tier);
    random.shuffle(deck);

    final clues = <LogicClue>[];
    var possible = inputs;
    if (tier == LogicTier.starter) {
      final anchor = random.next(count);
      final direct = [
        (
          left: (group: LogicGroup.person, index: anchor),
          kind: LogicClueKind.same,
          right: (group: LogicGroup.house, index: target.houses[anchor]),
        ),
        (
          left: (group: LogicGroup.person, index: anchor),
          kind: LogicClueKind.same,
          right: (group: LogicGroup.pet, index: target.pets[anchor]),
        ),
      ];
      clues.addAll(direct);
      possible = possible
          .where((candidate) => direct.every(candidate.satisfies))
          .toList();
    }
    final requiredClues = clues.length;
    for (final clue in deck) {
      final reduced = possible
          .where((candidate) => candidate.satisfies(clue))
          .toList();
      if (reduced.length == possible.length) continue;
      clues.add(clue);
      possible = reduced;
      if (possible.length == 1) break;
    }
    if (possible.length != 1) {
      throw StateError('Logic Grid clue pool did not separate assignments.');
    }

    for (var index = clues.length - 1; index >= requiredClues; index--) {
      final probe = [...clues]..removeAt(index);
      if (LogicGridSolver.solve(count: count, clues: probe).take(2).length ==
          1) {
        clues.removeAt(index);
      }
    }
    return LogicPuzzle._(tier, List.unmodifiable(clues), possible.single);
  }

  final LogicTier tier;
  final List<LogicClue> clues;
  final LogicPlacement solution;

  LogicScore score(LogicPlacement answer) => _score(tier, solution, answer);

  static LogicScore gradeSeeded({
    required int seed,
    required LogicTier tier,
    required LogicPlacement answer,
  }) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    return _score(tier, _target(tier, _LogicRandom(seed)), answer);
  }

  static LogicPlacement _target(LogicTier tier, _LogicRandom random) {
    final candidates = LogicGridSolver._assignments[tier.count]!;
    return candidates[random.next(candidates.length)];
  }

  static LogicScore _score(
    LogicTier tier,
    LogicPlacement solution,
    LogicPlacement answer,
  ) {
    final count = tier.count;
    if (answer.houses.length != count) {
      throw ArgumentError('The assignment must match the puzzle size.');
    }
    var correct = 0;
    for (var index = 0; index < count; index++) {
      if (answer.houses[index] == solution.houses[index]) correct++;
      if (answer.pets[index] == solution.pets[index]) correct++;
    }
    final total = count * 2;
    return (
      correctEntries: correct,
      totalEntries: total,
      points: (100 * correct / total).round(),
      solved: correct == total,
    );
  }

  static List<LogicClue> _pool(
    int count,
    LogicPlacement target,
    LogicTier tier,
  ) {
    final items = [
      for (final group in LogicGroup.values)
        for (var index = 0; index < count; index++)
          (group: group, index: index),
    ];
    final clues = <LogicClue>[];
    for (var first = 0; first < items.length; first++) {
      for (var second = first + 1; second < items.length; second++) {
        final a = items[first];
        final b = items[second];
        if (a.group == LogicGroup.house && b.group == LogicGroup.house) {
          continue;
        }
        if (tier == LogicTier.advanced &&
            (a.group == LogicGroup.house || b.group == LogicGroup.house)) {
          continue;
        }
        final aHouse = target.houseOf(a);
        final bHouse = target.houseOf(b);
        if (aHouse == bHouse) {
          if (tier != LogicTier.advanced) {
            clues.add((left: a, kind: LogicClueKind.same, right: b));
          }
          continue;
        }
        if (a.group != b.group) {
          clues.add((left: a, kind: LogicClueKind.different, right: b));
        }
        clues.add((
          left: aHouse < bHouse ? a : b,
          kind: LogicClueKind.before,
          right: aHouse < bHouse ? b : a,
        ));
        if ((aHouse - bHouse).abs() == 1) {
          clues.add((left: a, kind: LogicClueKind.beside, right: b));
        }
      }
    }
    return clues;
  }
}

final class _LogicRandom {
  _LogicRandom(this._state);

  int _state;

  int next(int bound) {
    _state = (_state * 48271) % 2147483647;
    return _state % bound;
  }

  void shuffle<T>(List<T> items) {
    for (var index = items.length - 1; index > 0; index--) {
      final other = next(index + 1);
      final value = items[index];
      items[index] = items[other];
      items[other] = value;
    }
  }
}
