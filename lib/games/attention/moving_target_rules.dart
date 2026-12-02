import 'dart:math' as math;

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum MovingTargetTier {
  starter(5, 2, 3, 1, 5, 650),
  standard(6, 3, 3, 2, 7, 515),
  advanced(7, 3, 4, 3, 9, 405);

  const MovingTargetTier(
    this.rounds,
    this.rows,
    this.columns,
    this.targets,
    this.segments,
    this.segmentMs,
  );

  final int rounds;
  final int rows;
  final int columns;
  final int targets;
  final int segments;
  final int segmentMs;
}

enum MovingTargetMode { motion, stepByStep }

typedef MovingPoint = ({double x, double y});
typedef MovingSwap = ({int first, int second, bool clockwise});

final class MovingTargetPuzzle {
  MovingTargetPuzzle._(this.tier, this.swaps, this.marked) {
    var positions = List.generate(tier.rows * tier.columns, (slot) => slot);
    final placements = [positions];
    for (final segment in swaps) {
      final exchanged = {
        for (final swap in segment) ...{
          swap.first: swap.second,
          swap.second: swap.first,
        },
      };
      positions = positions.map((slot) => exchanged[slot] ?? slot).toList();
      placements.add(positions);
    }
    _placements = List.unmodifiable(placements.map(List<int>.unmodifiable));
  }

  final MovingTargetTier tier;
  final List<List<MovingSwap>> swaps;
  final Set<int> marked;
  late final List<List<int>> _placements;
  late final Set<int> targetSlots = Set.unmodifiable(
    marked.map((piece) => _placements.last[piece]),
  );

  int get slots => tier.rows * tier.columns;

  MovingPoint center(int slot) =>
      (x: slot % tier.columns + .5, y: slot ~/ tier.columns + .5);

  int slotAfter(int identity, int segments) => _placements[segments][identity];

  MovingPoint position(int identity, double at) {
    if (at <= 0) return center(identity);
    if (at >= swaps.length) return center(_placements.last[identity]);
    final segment = at.floor();
    final from = _placements[segment][identity];
    final to = _placements[segment + 1][identity];
    final start = center(from);
    if (from == to) return start;
    final end = center(to);
    final swap = swaps[segment].firstWhere(
      (pair) => pair.first == from || pair.second == from,
    );
    final angle = (swap.clockwise ? 1 : -1) * (at - segment) * math.pi;
    final midX = (start.x + end.x) / 2;
    final midY = (start.y + end.y) / 2;
    final dx = start.x - midX;
    final dy = start.y - midY;
    final advance = math.cos(angle);
    // Flatten the perpendicular arc so even edge swaps keep the whole piece
    // inside the track while the two pieces remain visibly separate.
    final lateral = .58 * math.sin(angle);
    return (
      x: midX + dx * advance - dy * lateral,
      y: midY + dx * lateral + dy * advance,
    );
  }
}

final class MovingTargetDeck {
  MovingTargetDeck({required int seed, required MovingTargetTier tier})
    : puzzles = _generate(seed, tier);

  MovingTargetDeck.practice()
    : puzzles = List.unmodifiable([
        MovingTargetPuzzle._(
          MovingTargetTier.starter,
          const [
            [(first: 1, second: 4, clockwise: true)],
            [(first: 0, second: 1, clockwise: true)],
            [(first: 4, second: 5, clockwise: false)],
            [(first: 3, second: 4, clockwise: true)],
            [(first: 2, second: 5, clockwise: true)],
          ],
          const {1},
        ),
      ]);

  static const gameId = 'ATT04';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<MovingTargetPuzzle> puzzles;

  static List<MovingTargetPuzzle> _generate(int seed, MovingTargetTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final layout = [
      for (var slot = 0; slot < tier.rows * tier.columns; slot++) ...[
        if ((slot + 1) % tier.columns != 0) (slot, slot + 1),
        if (slot + tier.columns < tier.rows * tier.columns)
          (slot, slot + tier.columns),
      ],
    ];
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _puzzle(tier, layout, random),
    ]);
  }

  static MovingTargetPuzzle _puzzle(
    MovingTargetTier tier,
    List<(int, int)> neighbors,
    SeededRandom random,
  ) {
    final slots = tier.rows * tier.columns;
    final moves = <List<MovingSwap>>[];
    final pieces = List.generate(slots, (slot) => slot);
    for (var phase = 0; phase < tier.segments; phase++) {
      final candidates = neighbors.toList();
      if (moves.isNotEmpty) {
        candidates.removeWhere(
          (edge) => moves.last.any(
            (swap) => (edge.$1, edge.$2) == (swap.first, swap.second),
          ),
        );
      }
      random.shuffle(candidates);
      final edges = [
        candidates.first,
        if (tier == MovingTargetTier.advanced)
          candidates.firstWhere((edge) {
            final first = candidates.first;
            return _farEnough(first, edge, tier.columns) &&
                (phase + 1 < tier.segments ||
                    !_restoresAll(pieces, first, edge));
          }),
      ];
      moves.add(
        List.unmodifiable([
          for (final (a, b) in edges)
            (first: a, second: b, clockwise: random.next(2) == 0),
        ]),
      );
      for (final (a, b) in edges) {
        _exchange(pieces, a, b);
      }
    }
    final displaced = [
      for (final (slot, piece) in pieces.indexed)
        if (slot != piece) piece,
    ];
    random.shuffle(displaced);
    final marked = Set<int>.unmodifiable(displaced.take(tier.targets));
    return MovingTargetPuzzle._(tier, List.unmodifiable(moves), marked);
  }

  static bool _farEnough((int, int) a, (int, int) b, int columns) {
    final dx =
        a.$1 % columns + a.$2 % columns - b.$1 % columns - b.$2 % columns;
    final dy =
        a.$1 ~/ columns + a.$2 ~/ columns - b.$1 ~/ columns - b.$2 ~/ columns;
    return dx * dx + dy * dy >= 10;
  }

  static bool _restoresAll(List<int> pieces, (int, int) a, (int, int) b) {
    final remaining = pieces.toList();
    for (final (first, second) in [a, b]) {
      _exchange(remaining, first, second);
    }
    return remaining.indexed.every((entry) => entry.$1 == entry.$2);
  }

  static void _exchange(List<int> slots, int a, int b) {
    final first = slots[a];
    slots[a] = slots[b];
    slots[b] = first;
  }
}

enum MovingTargetPhase { mark, track, select, review }

final class MovingTargetRun implements RoundRun {
  MovingTargetRun(this.deck, this.mode);

  static const scoreVersion = 1;
  static const startAction = '!';
  static const nextSwapAction = '?';
  static const selectAction = '~';
  static const gradeAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final MovingTargetDeck deck;
  final MovingTargetMode mode;
  final _picked = <int>{};
  var _round = 0;
  var _segment = 0;
  var _hits = 0;
  var _phase = MovingTargetPhase.mark;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _phase == MovingTargetPhase.review;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && matches == puzzle.marked.length;
  @override
  int get points => (100 * hits / (roundCount * puzzle.marked.length)).round();

  MovingTargetPuzzle get puzzle => deck.puzzles[round];
  MovingTargetPhase get phase => _phase;
  int get segment => _segment;
  int get hits => _hits;
  int get matches => _picked.intersection(puzzle.targetSlots).length;
  Set<int> get picked => Set.unmodifiable(_picked);

  static String pick(int slot) => slot.toRadixString(36);

  @override
  bool canApply(String action) {
    switch (phase) {
      case MovingTargetPhase.mark:
        return action == startAction;
      case MovingTargetPhase.track:
        return mode == MovingTargetMode.motion
            ? action == selectAction
            : action == nextSwapAction && segment < puzzle.swaps.length ||
                  action == selectAction && segment == puzzle.swaps.length;
      case MovingTargetPhase.select:
        if (action == gradeAction) {
          return _picked.length == puzzle.marked.length;
        }
        final slot = int.tryParse(action, radix: 36);
        return slot != null &&
            slot >= 0 &&
            slot < puzzle.slots &&
            pick(slot) == action &&
            (_picked.contains(slot) || _picked.length < puzzle.marked.length);
      case MovingTargetPhase.review:
        return action == advanceAction && !complete;
    }
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case startAction:
        _phase = MovingTargetPhase.track;
      case nextSwapAction:
        _segment++;
      case selectAction:
        _phase = MovingTargetPhase.select;
      case gradeAction:
        _hits += matches;
        _phase = MovingTargetPhase.review;
      case advanceAction:
        _round++;
        _segment = 0;
        _picked.clear();
        _phase = MovingTargetPhase.mark;
      default:
        final slot = int.parse(action, radix: 36);
        if (!_picked.remove(slot)) _picked.add(slot);
    }
    return true;
  }
}
