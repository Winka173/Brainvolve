import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum HanoiTier {
  starter(3),
  standard(4),
  advanced(5);

  const HanoiTier(this.disks);
  final int disks;
}

final class HanoiPuzzle {
  factory HanoiPuzzle({required int seed, required HanoiTier tier}) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final start = random.next(3);
    final goal = (start + 1 + random.next(2)) % 3;
    return HanoiPuzzle._(tier, start, goal, tier.disks);
  }

  const HanoiPuzzle._(this.tier, this.start, this.goal, this.disks);
  const HanoiPuzzle.practice() : this._(HanoiTier.starter, 0, 2, 2);

  static const gameId = 'PRB01';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final HanoiTier tier;
  final int start;
  final int goal;
  final int disks;
  int get minimum => (1 << disks) - 1;
}

final class HanoiRun implements RoundRun {
  HanoiRun(this.puzzle)
    : _pegs = List.generate(
        3,
        (peg) => [
          if (peg == puzzle.start)
            for (var size = puzzle.disks; size >= 1; size--) size,
        ],
      );

  static const scoreVersion = 1;
  static const undo = 'u';

  final HanoiPuzzle puzzle;
  final List<List<int>> _pegs;
  final _undo = <(int, int)>[];
  int _moves = 0;
  int _undoCount = 0;

  int get moves => _moves;
  int get undoCount => _undoCount;
  bool get canUndo => !complete && _undo.isNotEmpty;
  List<List<int>> get pegs => [for (final peg in _pegs) List.unmodifiable(peg)];
  @override
  int get round => 0;
  @override
  int get roundCount => 1;
  @override
  bool get correct => complete;
  @override
  bool get reviewing => complete;
  @override
  bool get complete => _pegs[puzzle.goal].length == puzzle.disks;
  @override
  int get points => complete ? (100 * puzzle.minimum / _moves).round() : 0;

  static String command(int from, int to) => (from * 3 + to).toString();

  bool canSubmitMove(int from, int to) =>
      !complete &&
      from >= 0 &&
      from < 3 &&
      to >= 0 &&
      to < 3 &&
      from != to &&
      _pegs[from].isNotEmpty &&
      (_pegs[to].isEmpty || _pegs[from].last < _pegs[to].last);

  @override
  bool canApply(String action) {
    if (action == undo) return canUndo;
    final move = _move(action);
    return move != null && canSubmitMove(move.$1, move.$2);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    if (action == undo) {
      final (from, to) = _undo.removeLast();
      _pegs[from].add(_pegs[to].removeLast());
      _undoCount++;
    } else {
      final (from, to) = _move(action)!;
      _pegs[to].add(_pegs[from].removeLast());
      _undo.add((from, to));
    }
    _moves++;
    return true;
  }

  static (int, int)? _move(String action) {
    final code = int.tryParse(action);
    if (action.length != 1 || code == null || code < 0 || code > 8) return null;
    return (code ~/ 3, code % 3);
  }
}
