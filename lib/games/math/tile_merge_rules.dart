import 'dart:math' as math;

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

/// Tile Merge (a short 2048): slide the tiles; equal tiles that meet merge
/// into their sum. Reach the target tile within the move limit. New tiles
/// come from the seed, so a run always replays the same way.
enum TileMergeTier {
  starter(128, 150),
  standard(256, 260),
  advanced(512, 420);

  const TileMergeTier(this.target, this.moveLimit);

  final int target;
  final int moveLimit;
}

enum SlideDirection { up, down, left, right }

/// Slides one line toward its start; returns the new line and the points
/// (sum of merged tiles).
(List<int>, int) slideLine(List<int> line) {
  final tiles = line.where((v) => v != 0).toList();
  final out = <int>[];
  var gained = 0;
  for (var i = 0; i < tiles.length; i++) {
    if (i + 1 < tiles.length && tiles[i] == tiles[i + 1]) {
      out.add(tiles[i] * 2);
      gained += tiles[i] * 2;
      i++;
    } else {
      out.add(tiles[i]);
    }
  }
  while (out.length < line.length) {
    out.add(0);
  }
  return (out, gained);
}

/// The board after sliding in [direction] (4 x 4, row-major).
List<int> slideBoard(List<int> board, SlideDirection direction) {
  const n = 4;
  final next = List.filled(n * n, 0);
  for (var k = 0; k < n; k++) {
    final idx = switch (direction) {
      SlideDirection.left => [for (var i = 0; i < n; i++) k * n + i],
      SlideDirection.right => [for (var i = n - 1; i >= 0; i--) k * n + i],
      SlideDirection.up => [for (var i = 0; i < n; i++) i * n + k],
      SlideDirection.down => [for (var i = n - 1; i >= 0; i--) i * n + k],
    };
    final (line, _) = slideLine([for (final i in idx) board[i]]);
    for (var i = 0; i < n; i++) {
      next[idx[i]] = line[i];
    }
  }
  return next;
}

final class TileMergeDeck {
  TileMergeDeck({required this.seed, required this.tier}) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
  }

  TileMergeDeck.practice() : seed = 7, tier = TileMergeTier.starter;

  static const gameId = 'MAT21';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final int seed;
  final TileMergeTier tier;
}

/// Single-character actions: 'u', 'd', 'l', 'r' slide; a slide that moves
/// nothing is refused. [advanceAction] is unused (one board per run).
final class TileMergeRun implements RoundRun {
  TileMergeRun(this.deck) : _random = SeededRandom(deck.seed) {
    _spawn();
    _spawn();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const actions = {
    'u': SlideDirection.up,
    'd': SlideDirection.down,
    'l': SlideDirection.left,
    'r': SlideDirection.right,
  };

  final TileMergeDeck deck;
  final SeededRandom _random;
  var _board = List.filled(16, 0);
  var _moves = 0;
  var _score = 0;
  var _reviewing = false;

  /// The cell of the most recently added tile.
  int? lastSpawn;

  List<int> get board => List.unmodifiable(_board);
  int get moves => _moves;
  int get movesLeft => deck.tier.moveLimit - _moves;
  int get score => _score;
  int get best => _board.reduce(math.max);
  bool get reachedTarget => best >= deck.tier.target;

  void _spawn() {
    final empty = [
      for (var i = 0; i < 16; i++)
        if (_board[i] == 0) i,
    ];
    if (empty.isEmpty) return;
    final cell = empty[_random.next(empty.length)];
    _board[cell] = _random.next(10) == 0 ? 4 : 2;
    lastSpawn = cell;
  }

  bool _canSlide(SlideDirection d) {
    final next = slideBoard(_board, d);
    for (var i = 0; i < 16; i++) {
      if (next[i] != _board[i]) return true;
    }
    return false;
  }

  bool get stuck => !SlideDirection.values.any(_canSlide);

  @override
  int get round => 0;
  @override
  int get roundCount => 1;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && reachedTarget;
  @override
  bool get complete => reviewing;

  /// The share of the way (in doublings) from a 2 to the target tile.
  @override
  int get points {
    final reached = math.log(best) / math.ln2 - 1;
    final needed = math.log(deck.tier.target) / math.ln2 - 1;
    return (100 * (reached / needed).clamp(0, 1)).round();
  }

  @override
  bool canApply(String action) {
    if (reviewing) return false;
    final d = actions[action];
    return d != null && _canSlide(d);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    final d = actions[action]!;
    const n = 4;
    for (var k = 0; k < n; k++) {
      final idx = switch (d) {
        SlideDirection.left => [for (var i = 0; i < n; i++) k * n + i],
        SlideDirection.right => [for (var i = n - 1; i >= 0; i--) k * n + i],
        SlideDirection.up => [for (var i = 0; i < n; i++) i * n + k],
        SlideDirection.down => [for (var i = n - 1; i >= 0; i--) i * n + k],
      };
      final (_, gained) = slideLine([for (final i in idx) _board[i]]);
      _score += gained;
    }
    _board = slideBoard(_board, d);
    _moves++;
    _spawn();
    if (reachedTarget || stuck || _moves >= deck.tier.moveLimit) {
      _reviewing = true;
    }
    return true;
  }
}

const tileMergeScoreVersion = TileMergeRun.scoreVersion;
