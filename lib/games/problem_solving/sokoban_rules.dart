import 'dart:collection';

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum SokobanTier {
  starter(rounds: 4, size: 6, boxes: 1, pulls: 12, minPushes: 3),
  standard(rounds: 4, size: 7, boxes: 2, pulls: 24, minPushes: 6),
  advanced(rounds: 4, size: 7, boxes: 3, pulls: 36, minPushes: 9);

  const SokobanTier({
    required this.rounds,
    required this.size,
    required this.boxes,
    required this.pulls,
    required this.minPushes,
  });

  final int rounds;

  /// Width and height including the outer wall.
  final int size;
  final int boxes;

  /// Random backward pulls used to build the level.
  final int pulls;

  /// Fewest pushes the best solution may need.
  final int minPushes;
}

enum Move {
  up(-1, 0, 'u'),
  right(0, 1, 'r'),
  down(1, 0, 'd'),
  left(0, -1, 'l');

  const Move(this.dr, this.dc, this.code);
  final int dr;
  final int dc;
  final String code;
}

final class SokobanLevel {
  SokobanLevel({
    required this.size,
    required Iterable<int> walls,
    required Iterable<int> goals,
    required Iterable<int> boxes,
    required this.player,
  }) : walls = Set.unmodifiable(walls),
       goals = Set.unmodifiable(goals),
       boxes = Set.unmodifiable(boxes);

  final int size;
  final Set<int> walls;
  final Set<int> goals;
  final Set<int> boxes;
  final int player;

  int step(int cell, Move move) =>
      (cell ~/ size + move.dr) * size + cell % size + move.dc;

  /// Floor squares from which a box can still be pushed onto some goal.
  late final Set<int> live = () {
    final seen = {...goals};
    final queue = Queue.of(goals);
    while (queue.isNotEmpty) {
      final box = queue.removeFirst();
      for (final move in Move.values) {
        // A box at `from` pushed by `move` lands on `box`; the player stands
        // behind it at `behind`.
        final from = step(box, Move.values[(move.index + 2) % 4]);
        final behind = step(from, Move.values[(move.index + 2) % 4]);
        if (walls.contains(from) || walls.contains(behind)) continue;
        if (seen.add(from)) queue.add(from);
      }
    }
    return seen;
  }();

  /// Fewest pushes to put every box on a goal, by breadth-first search over
  /// box positions and the player's reachable region; null if impossible.
  int? solvePushes({int limit = 200000}) {
    // Boxes and the smallest square the player can reach, packed into an int.
    int key(Set<int> boxes, int player) {
      final region = _reach(boxes, player);
      final anchor = region.reduce((a, b) => a < b ? a : b);
      return (boxes.toList()..sort()).fold(0, (k, cell) => k * 64 + cell) * 64 +
          anchor;
    }

    final start = (boxes, player);
    final seen = {key(boxes, player)};
    var frontier = [start];
    for (var depth = 0; frontier.isNotEmpty; depth++) {
      final next = <(Set<int>, int)>[];
      for (final (bx, pl) in frontier) {
        if (bx.every(goals.contains)) return depth;
        final region = _reach(bx, pl);
        for (final box in bx) {
          for (final move in Move.values) {
            final behind = step(box, Move.values[(move.index + 2) % 4]);
            final target = step(box, move);
            if (!region.contains(behind)) continue;
            if (walls.contains(target) || bx.contains(target)) continue;
            if (!live.contains(target)) continue;
            final moved = {...bx}
              ..remove(box)
              ..add(target);
            if (seen.add(key(moved, box))) next.add((moved, box));
          }
        }
        if (seen.length > limit) return null;
      }
      frontier = next;
    }
    return null;
  }

  Set<int> _reach(Set<int> boxes, int player) {
    final seen = {player};
    final queue = Queue.of([player]);
    while (queue.isNotEmpty) {
      final cell = queue.removeFirst();
      for (final move in Move.values) {
        final next = step(cell, move);
        if (walls.contains(next) || boxes.contains(next)) continue;
        if (seen.add(next)) queue.add(next);
      }
    }
    return seen;
  }
}

final class SokobanDeck {
  SokobanDeck({required int seed, required this.tier})
    : levels = _generate(seed, tier);

  SokobanDeck.practice()
    : tier = SokobanTier.starter,
      levels = List.unmodifiable([
        SokobanLevel(
          size: 5,
          walls: [
            for (var i = 0; i < 25; i++)
              if (i < 5 || i >= 20 || i % 5 == 0 || i % 5 == 4) i,
          ],
          goals: const [8],
          boxes: const [7],
          player: 6,
        ),
      ]);

  static const gameId = 'PRB05';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final SokobanTier tier;
  final List<SokobanLevel> levels;

  static List<SokobanLevel> _generate(int seed, SokobanTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  /// Puts boxes on goals and pulls them backwards at random, so the level is
  /// solvable by construction; the solver then confirms the push count.
  static SokobanLevel _build(SeededRandom random, SokobanTier tier) {
    final n = tier.size;
    while (true) {
      final walls = <int>{
        for (var i = 0; i < n * n; i++)
          if (i < n || i >= n * (n - 1) || i % n == 0 || i % n == n - 1) i,
      };
      final interior = [
        for (var i = 0; i < n * n; i++)
          if (!walls.contains(i)) i,
      ];
      for (var extra = random.next(3); extra > 0; extra--) {
        walls.add(interior[random.next(interior.length)]);
      }
      final floor = [
        for (final i in interior)
          if (!walls.contains(i)) i,
      ];
      random.shuffle(floor);
      final goals = floor.take(tier.boxes).toSet();
      final boxes = {...goals};
      var player = floor[tier.boxes];
      final probe = SokobanLevel(
        size: n,
        walls: walls,
        goals: goals,
        boxes: boxes,
        player: player,
      );
      for (var pull = 0; pull < tier.pulls * 6; pull++) {
        final move = Move.values[random.next(4)];
        final ahead = probe.step(player, move);
        if (walls.contains(ahead) || boxes.contains(ahead)) continue;
        // Pull: the box behind the player follows into the player's square.
        final behind = probe.step(player, Move.values[(move.index + 2) % 4]);
        if (boxes.contains(behind) && random.next(3) > 0) {
          boxes
            ..remove(behind)
            ..add(player);
        }
        player = ahead;
      }
      if (boxes.any(goals.contains)) continue;
      final level = SokobanLevel(
        size: n,
        walls: walls,
        goals: goals,
        boxes: boxes,
        player: player,
      );
      final pushes = level.solvePushes();
      if (pushes != null && pushes >= tier.minPushes) return level;
    }
  }
}

final class SokobanRun implements RoundRun {
  SokobanRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const giveUpAction = '+';
  static const undoAction = 'z';
  static const restartAction = 'c';
  static const editLimit = 300;
  static String moveAction(Move move) => move.code;

  final SokobanDeck deck;
  final _boxes = <int>{};
  final _history = <(int, Set<int>)>[];
  var _player = 0;
  var _round = 0;
  var _edits = 0;
  var _moves = 0;
  var _totalCorrect = 0;
  var _reviewing = false;
  var _solved = false;

  SokobanLevel get level => deck.levels[round];
  Set<int> get boxes => Set.unmodifiable(_boxes);
  int get player => _player;
  int get moves => _moves;
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;
  bool get onGoals => _boxes.every(level.goals.contains);

  @override
  int get round => _round;
  @override
  int get roundCount => deck.levels.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && _solved;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  bool _legal(Move move) {
    final ahead = level.step(_player, move);
    if (level.walls.contains(ahead)) return false;
    if (!_boxes.contains(ahead)) return true;
    final beyond = level.step(ahead, move);
    return !level.walls.contains(beyond) && !_boxes.contains(beyond);
  }

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == giveUpAction) return true;
    if (exhausted) return false;
    if (action == undoAction) return _history.isNotEmpty;
    if (action == restartAction) return _history.isNotEmpty;
    final move = Move.values.where((m) => m.code == action).firstOrNull;
    return move != null && _legal(move);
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
        final (player, boxes) = _history.removeLast();
        _player = player;
        _boxes
          ..clear()
          ..addAll(boxes);
        _moves--;
      case restartAction:
        _edits++;
        _history.clear();
        _player = level.player;
        _boxes
          ..clear()
          ..addAll(level.boxes);
        _moves = 0;
      default:
        _edits++;
        final move = Move.values.firstWhere((m) => m.code == action);
        _history.add((_player, {..._boxes}));
        final ahead = level.step(_player, move);
        if (_boxes.remove(ahead)) _boxes.add(level.step(ahead, move));
        _player = ahead;
        _moves++;
        if (onGoals) {
          _reviewing = true;
          _solved = true;
          _totalCorrect++;
        }
    }
    return true;
  }

  void _reset() {
    _history.clear();
    _player = level.player;
    _boxes
      ..clear()
      ..addAll(level.boxes);
    _edits = 0;
    _moves = 0;
    _solved = false;
  }
}
