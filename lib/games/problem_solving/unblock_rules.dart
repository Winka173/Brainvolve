import 'dart:typed_data';

import '../framework/choice_run.dart';
import '../framework/deck_cache.dart';
import '../framework/seeded_random.dart';

enum UnblockTier {
  starter(rounds: 4, blockers: 5, minSteps: 4),
  standard(rounds: 4, blockers: 6, minSteps: 7),
  advanced(rounds: 4, blockers: 8, minSteps: 10);

  const UnblockTier({
    required this.rounds,
    required this.blockers,
    required this.minSteps,
  });

  final int rounds;
  final int blockers;

  /// Fewest single-square slides the shortest solution may need.
  final int minSteps;
}

const boardSize = 6;

/// The row the target block sits in; it leaves through the right edge.
const exitRow = 2;

/// A block covering [length] squares from ([row], [column]).
final class Block {
  const Block(this.row, this.column, this.length, {required this.across});

  final int row;
  final int column;
  final int length;

  /// Whether the block lies left to right; otherwise top to bottom.
  final bool across;

  Iterable<int> get cells sync* {
    for (var i = 0; i < length; i++) {
      yield across
          ? row * boardSize + column + i
          : (row + i) * boardSize + column;
    }
  }

  Block shifted(int by) => across
      ? Block(row, column + by, length, across: true)
      : Block(row + by, column, length, across: false);
}

/// Board positions as one string, for search keys and equality.
String boardKey(List<Block> blocks) =>
    blocks.map((b) => '${b.row}${b.column}').join();

/// Whether block [index] can slide by [by] (plus or minus one) on [blocks].
bool canSlide(List<Block> blocks, int index, int by) {
  final moved = blocks[index].shifted(by);
  final edge = moved.across ? moved.column : moved.row;
  if (edge < 0 || edge + moved.length > boardSize) return false;
  final taken = <int>{
    for (final (i, b) in blocks.indexed)
      if (i != index) ...b.cells,
  };
  return moved.cells.every((cell) => !taken.contains(cell));
}

/// The target (block 0) is free when it reaches the right edge.
bool freed(List<Block> blocks) =>
    blocks.first.column + blocks.first.length == boardSize;

/// Fewest single-square slides to free the target, by breadth-first search;
/// null when impossible or larger than [limit] states.
///
/// A state is each block's offset along its own axis, packed into one number
/// with as many values per block as it has places.
int? shortestSteps(List<Block> start, {int limit = 60000}) {
  final count = start.length;
  final places = [for (final b in start) boardSize - b.length + 1];
  final weight = List.filled(count, 1);
  var states = 1;
  for (var k = 0; k < count; k++) {
    weight[k] = states;
    states *= places[k];
  }
  // The square at offset 0 and the distance between squares, per block.
  final origin = [
    for (final b in start) b.across ? b.row * boardSize : b.column,
  ];
  final stride = [for (final b in start) b.across ? 1 : boardSize];

  var first = 0;
  for (final (k, b) in start.indexed) {
    first += (b.across ? b.column : b.row) * weight[k];
  }
  final seen = Uint32List(states ~/ 32 + 1); // One bit per state.
  var seenCount = 0;
  bool fresh(int state) {
    final word = state >> 5, bit = 1 << (state & 31);
    if (seen[word] & bit != 0) return false;
    seen[word] |= bit;
    seenCount++;
    return true;
  }

  fresh(first);
  final used = Uint8List(boardSize * boardSize);
  var frontier = [first];
  final goal = boardSize - start.first.length;
  for (var depth = 0; frontier.isNotEmpty; depth++) {
    final next = <int>[];
    for (final state in frontier) {
      if (state % places[0] == goal) return depth;
      used.fillRange(0, used.length, 0);
      for (var k = 0; k < count; k++) {
        var cell = origin[k] + state ~/ weight[k] % places[k] * stride[k];
        for (var i = start[k].length; i > 0; i--) {
          used[cell] = 1;
          cell += stride[k];
        }
      }
      for (var k = 0; k < count; k++) {
        final at = state ~/ weight[k] % places[k];
        final cell = origin[k] + at * stride[k];
        if (at > 0 && used[cell - stride[k]] == 0) {
          final moved = state - weight[k];
          if (fresh(moved)) next.add(moved);
        }
        if (at + 1 < places[k] &&
            used[cell + start[k].length * stride[k]] == 0) {
          final moved = state + weight[k];
          if (fresh(moved)) next.add(moved);
        }
      }
    }
    if (seenCount > limit) return null;
    frontier = next;
  }
  return null;
}

final class UnblockPuzzle {
  UnblockPuzzle(Iterable<Block> blocks) : blocks = List.unmodifiable(blocks);

  /// Block 0 is the target; the rest are blockers.
  final List<Block> blocks;
}

final class UnblockDeck {
  UnblockDeck({required int seed, required this.tier})
    : puzzles = _cache.get((seed, tier), () => _generate(seed, tier));

  static final _cache = DeckCache<(int, UnblockTier), List<UnblockPuzzle>>();

  UnblockDeck.practice()
    : tier = UnblockTier.starter,
      puzzles = List.unmodifiable([
        UnblockPuzzle(const [
          Block(exitRow, 0, 2, across: true),
          Block(1, 3, 2, across: false),
        ]),
      ]);

  static const gameId = 'PRB06';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final UnblockTier tier;
  final List<UnblockPuzzle> puzzles;

  static List<UnblockPuzzle> _generate(int seed, UnblockTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  static UnblockPuzzle _build(SeededRandom random, UnblockTier tier) {
    while (true) {
      final blocks = [Block(exitRow, random.next(2), 2, across: true)];
      for (
        var tries = 0;
        tries < 200 && blocks.length <= tier.blockers;
        tries++
      ) {
        final across = random.next(2) == 0;
        final length = random.next(4) == 0 ? 3 : 2;
        // No other block lies across the exit row, or it could never clear.
        final row = random.next(across ? boardSize : boardSize - length + 1);
        if (across && row == exitRow) continue;
        final column = random.next(across ? boardSize - length + 1 : boardSize);
        final block = Block(row, column, length, across: across);
        final taken = {for (final b in blocks) ...b.cells};
        if (block.cells.any(taken.contains)) continue;
        blocks.add(block);
      }
      if (blocks.length <= tier.blockers) continue;
      final steps = shortestSteps(blocks);
      if (steps != null && steps >= tier.minSteps) {
        return UnblockPuzzle(blocks);
      }
    }
  }
}

final class UnblockRun implements RoundRun {
  UnblockRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const giveUpAction = '+';
  static const undoAction = 'z';
  static const restartAction = 'c';
  static const forwardAction = 'f';
  static const backAction = 'b';
  static const editLimit = 300;
  static const _blockBase = 0x0C00;
  static String selectAction(int block) =>
      String.fromCharCode(_blockBase + block);

  final UnblockDeck deck;
  final _blocks = <Block>[];
  final _history = <List<Block>>[];
  var _selected = 0;
  var _round = 0;
  var _edits = 0;
  var _moves = 0;
  var _totalCorrect = 0;
  var _reviewing = false;
  var _solved = false;

  UnblockPuzzle get puzzle => deck.puzzles[round];
  List<Block> get blocks => List.unmodifiable(_blocks);
  int get selected => _selected;
  int get moves => _moves;
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && _solved;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == giveUpAction) return true;
    if (exhausted) return false;
    return switch (action) {
      undoAction || restartAction => _history.isNotEmpty,
      forwardAction => canSlide(_blocks, _selected, 1),
      backAction => canSlide(_blocks, _selected, -1),
      _ =>
        action.length == 1 &&
            action.codeUnitAt(0) - _blockBase >= 0 &&
            action.codeUnitAt(0) - _blockBase < _blocks.length &&
            action.codeUnitAt(0) - _blockBase != _selected,
    };
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _reset();
      case giveUpAction:
        _reviewing = true;
        _solved = false;
      case undoAction:
        _edits++;
        _blocks.setAll(0, _history.removeLast());
        _moves--;
      case restartAction:
        _edits++;
        _history.clear();
        _blocks.setAll(0, puzzle.blocks);
        _moves = 0;
      case forwardAction || backAction:
        _edits++;
        _history.add([..._blocks]);
        _blocks[_selected] = _blocks[_selected].shifted(
          action == forwardAction ? 1 : -1,
        );
        _moves++;
        if (freed(_blocks)) {
          _reviewing = true;
          _solved = true;
          _totalCorrect++;
        }
      default:
        _edits++;
        _selected = action.codeUnitAt(0) - _blockBase;
    }
    return true;
  }

  void _reset() {
    _history.clear();
    _blocks
      ..clear()
      ..addAll(puzzle.blocks);
    _selected = 0;
    _edits = 0;
    _moves = 0;
    _solved = false;
  }
}
