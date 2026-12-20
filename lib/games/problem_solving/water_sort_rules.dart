import '../framework/seeded_random.dart';

enum WaterTier {
  starter(3, 3, 8, 3),
  standard(4, 4, 13, 5),
  advanced(5, 4, 19, 7);

  const WaterTier(
    this.colors,
    this.capacity,
    this.scrambleSteps,
    this.minimumBoundaries,
  );

  final int colors;
  final int capacity;
  final int scrambleSteps;
  final int minimumBoundaries;
}

typedef WaterMove = ({int from, int to});

final class WaterBoard {
  WaterBoard._(this.capacity, Iterable<List<int>> content)
    : tubes = List.unmodifiable(content.map(List<int>.unmodifiable));

  final int capacity;
  final List<List<int>> tubes;

  bool get solved => tubes.every(
    (tube) =>
        tube.isEmpty ||
        (tube.length == capacity && tube.every((color) => color == tube.first)),
  );

  /// Share of colours already finished (a full tube of one colour), 0 to 1.
  double get progress {
    final colours = tubes.fold(0, (sum, tube) => sum + tube.length) ~/ capacity;
    if (colours == 0) return 1;
    final done = tubes
        .where(
          (tube) =>
              tube.length == capacity &&
              tube.every((color) => color == tube.first),
        )
        .length;
    return done / colours;
  }

  late final _unordered = (tubes.map((tube) => tube.join()).toList()..sort())
      .join('|');

  late final int boundaries = _countBoundaries();

  int _countBoundaries() {
    var count = 0;
    for (final tube in tubes) {
      for (var index = 1; index < tube.length; index++) {
        if (tube[index - 1] != tube[index]) count++;
      }
    }
    return count;
  }

  int pourAmount(WaterMove move) {
    if (move.from == move.to ||
        move.from < 0 ||
        move.from >= tubes.length ||
        move.to < 0 ||
        move.to >= tubes.length) {
      return 0;
    }
    final source = tubes[move.from];
    final destination = tubes[move.to];
    if (source.isEmpty ||
        destination.length == capacity ||
        (destination.isNotEmpty && destination.last != source.last)) {
      return 0;
    }
    final color = source.last;
    final room = capacity - destination.length;
    return source.reversed.take(room).takeWhile((unit) => unit == color).length;
  }

  WaterBoard? pour(WaterMove move) {
    final count = pourAmount(move);
    if (count == 0) return null;
    return _transfer(move.from, move.to, count);
  }

  WaterBoard _transfer(int from, int to, int amount) {
    final source = tubes[from];
    return WaterBoard._(capacity, [
      for (final (index, tube) in tubes.indexed)
        if (index == from)
          tube.take(tube.length - amount).toList()
        else if (index == to)
          [...tube, ...source.skip(source.length - amount)]
        else
          tube,
    ]);
  }
}

final class WaterPuzzle {
  WaterPuzzle._(this.seed, this.tier, this.start, List<WaterMove> solution)
    : solution = List.unmodifiable(solution);

  static const gameId = 'PRB02';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  factory WaterPuzzle.generate({required int seed, required WaterTier tier}) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final initialTubes = [
      for (var color = 0; color < tier.colors; color++)
        List.filled(tier.capacity, color),
      <int>[],
      <int>[],
    ];
    final solved = WaterBoard._(tier.capacity, initialTubes);
    WaterBoard? best;
    List<WaterMove> bestPath = [];
    for (var attempt = 0; attempt < 8; attempt++) {
      var board = solved;
      final visited = {board._unordered};
      final path = <WaterMove>[];
      for (var step = 0; step < tier.scrambleSteps; step++) {
        final choices = _previous(board, visited);
        if (choices.isEmpty) break;
        final mostMixed = choices.fold(
          0,
          (most, candidate) =>
              candidate.$1.boundaries > most ? candidate.$1.boundaries : most,
        );
        final shortlist = choices
            .where(
              (entry) =>
                  entry.$1.boundaries >= mostMixed - (step.isEven ? 0 : 1),
            )
            .toList();
        final (previous, move) = shortlist[random.next(shortlist.length)];
        path.add(move);
        board = previous;
        visited.add(board._unordered);
        final currentBest = best;
        if (currentBest == null ||
            board.boundaries > currentBest.boundaries ||
            (board.boundaries == currentBest.boundaries &&
                path.length > bestPath.length)) {
          best = board;
          bestPath = path.toList();
        }
      }
      if (best != null &&
          best.boundaries >= tier.minimumBoundaries &&
          bestPath.length >= tier.scrambleSteps - 2) {
        break;
      }
    }
    final permuted = List.generate(initialTubes.length, (index) => index);
    random.shuffle(permuted);
    return WaterPuzzle._(
      seed,
      tier,
      WaterBoard._(tier.capacity, [
        for (final index in permuted) best!.tubes[index],
      ]),
      [
        for (final move in bestPath.reversed)
          (from: permuted.indexOf(move.from), to: permuted.indexOf(move.to)),
      ],
    );
  }

  static List<(WaterBoard, WaterMove)> _previous(
    WaterBoard next,
    Set<String> visited,
  ) {
    final result = <(WaterBoard, WaterMove)>[];
    final tubes = next.tubes;
    for (var from = 0; from < tubes.length; from++) {
      final sourceAfter = tubes[from];
      if (sourceAfter.length == next.capacity) continue;
      for (var to = 0; to < tubes.length; to++) {
        final destinationAfter = tubes[to];
        if (from == to || destinationAfter.isEmpty) continue;
        final color = destinationAfter.last;
        final group = destinationAfter.reversed
            .takeWhile((unit) => unit == color)
            .length;
        for (var volume = 1; volume <= group; volume++) {
          if (sourceAfter.length + volume > next.capacity) break;
          if (volume == group && volume != destinationAfter.length) continue;
          if (sourceAfter.isNotEmpty &&
              sourceAfter.last == color &&
              destinationAfter.length != next.capacity) {
            continue;
          }
          final previous = next._transfer(to, from, volume);
          if (!visited.contains(previous._unordered)) {
            result.add((previous, (from: from, to: to)));
          }
        }
      }
    }
    return result;
  }

  final int seed;
  final WaterTier tier;
  final WaterBoard start;
  final List<WaterMove> solution;
}

final class WaterRun {
  WaterRun(this.puzzle) : _board = puzzle.start, _history = [];

  WaterRun.copy(WaterRun original)
    : puzzle = original.puzzle,
      _board = original._board,
      _moves = original._moves,
      _history = original._history.toList();

  static const scoreVersion = 1;

  final WaterPuzzle puzzle;
  WaterBoard _board;
  final List<WaterBoard> _history;
  int _moves = 0;
  WaterBoard get board => _board;
  int get moves => _moves;
  bool get canUndo => _history.isNotEmpty && !board.solved;
  int get points => !board.solved
      ? 0
      : (100 - 2 * (moves - puzzle.solution.length).clamp(0, 50)).clamp(0, 100);

  bool pour(WaterMove move) {
    if (board.solved) return false;
    final poured = board.pour(move);
    if (poured == null) return false;
    _history.add(board);
    _board = poured;
    _moves++;
    return true;
  }

  bool undo() {
    if (!canUndo) return false;
    _board = _history.removeLast();
    return true;
  }
}
