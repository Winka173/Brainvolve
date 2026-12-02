import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum TrailConnectTier {
  starter(3, 4, 6, 3, false),
  standard(4, 5, 8, 4, true),
  advanced(5, 5, 10, 5, true);

  const TrailConnectTier(
    this.rounds,
    this.side,
    this.targets,
    this.decoys,
    this.alternating,
  );
  final int rounds;
  final int side;
  final int targets;
  final int decoys;
  final bool alternating;
}

typedef TrailLabel = ({bool letter, int ordinal});

final class TrailBoard {
  TrailBoard(this.tier, Map<int, TrailLabel> nodes, Iterable<int> path)
    : nodes = Map.unmodifiable(nodes),
      path = List.unmodifiable(path);

  final TrailConnectTier tier;
  final Map<int, TrailLabel> nodes;
  final List<int> path;

  static TrailLabel labelAt(TrailConnectTier tier, int index) => (
    letter: tier.alternating && index.isOdd,
    ordinal: (tier.alternating ? index ~/ 2 : index) + 1,
  );
}

final class TrailConnectDeck {
  TrailConnectDeck({required int seed, required TrailConnectTier tier})
    : boards = _generate(seed, tier);

  TrailConnectDeck.practice()
    : boards = List.unmodifiable([
        TrailBoard(
          TrailConnectTier.standard,
          const {
            1: (letter: true, ordinal: 2),
            6: (letter: false, ordinal: 3),
            10: (letter: false, ordinal: 1),
            13: (letter: false, ordinal: 2),
            19: (letter: true, ordinal: 1),
          },
          const [10, 19, 13, 1],
        ),
      ]);

  static const gameId = 'ATT12';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<TrailBoard> boards;

  static List<TrailBoard> _generate(int seed, TrailConnectTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _board(random, tier),
    ]);
  }

  static TrailBoard _board(SeededRandom random, TrailConnectTier tier) {
    final side = tier.side;
    final offset = random.next(2);
    final playable = <int>[];
    final decoys = <int>[];
    for (var index = 0; index < side * side; index++) {
      final group = (index ~/ side + index % side) % 2 == offset
          ? playable
          : decoys;
      group.add(index);
    }
    random.shuffle(playable);
    random.shuffle(decoys);
    final path = playable.take(tier.targets).toList();
    return TrailBoard(tier, {
      for (final (index, cell) in path.indexed)
        cell: TrailBoard.labelAt(tier, index),
      for (var index = 0; index < tier.decoys; index++)
        decoys[index]: TrailBoard.labelAt(tier, tier.targets + index),
    }, path);
  }
}

final class TrailConnectRun implements RoundRun {
  TrailConnectRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String select(int cell) => cell.toRadixString(36);

  final TrailConnectDeck deck;
  final _path = <int>[];
  final _rejected = <int>{};
  var _round = 0;
  var _moves = 0;
  var _mistakes = 0;
  var _roundMistakes = 0;
  int? _wrong;

  TrailBoard get board => deck.boards[round];
  List<int> get path => List.unmodifiable(_path);
  int get position => _path.length;
  int get mistakes => _mistakes;
  int get moves => _moves;
  int? get wrong => _wrong;
  bool linked(int cell) => _path.contains(cell);
  bool rejected(int cell) => _rejected.contains(cell);
  int get roundMistakes => _roundMistakes;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.boards.length;
  @override
  bool get reviewing => position == board.path.length;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && roundMistakes == 0;
  @override
  int get points => moves == 0 ? 0 : (100 * moves / (moves + mistakes)).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    final cell = int.tryParse(action, radix: 36);
    return cell != null &&
        select(cell) == action &&
        board.nodes.containsKey(cell) &&
        !linked(cell) &&
        !rejected(cell);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    if (action == advanceAction) {
      _round++;
      _path.clear();
      _rejected.clear();
      _roundMistakes = 0;
      _wrong = null;
      return true;
    }
    final cell = int.parse(action, radix: 36);
    if (cell == board.path[position]) {
      _path.add(cell);
      _moves++;
      _wrong = null;
      _rejected.clear();
    } else {
      _wrong = cell;
      _rejected.add(cell);
      _roundMistakes++;
      _mistakes++;
    }
    return true;
  }
}
