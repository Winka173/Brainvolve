import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum ChainReactionTier {
  starter(rounds: 5, size: 5, elements: 4, turnable: 2),
  standard(rounds: 5, size: 6, elements: 6, turnable: 3),
  advanced(rounds: 5, size: 6, elements: 8, turnable: 4);

  const ChainReactionTier({
    required this.rounds,
    required this.size,
    required this.elements,
    required this.turnable,
  });

  final int rounds;
  final int size;
  final int elements;
  final int turnable;
}

/// Directions in clockwise order: up, right, down, left.
const steps = [(-1, 0), (0, 1), (1, 0), (0, -1)];

final class ChainBoard {
  ChainBoard({
    required this.size,
    required Iterable<(int, int)> cells,
    required Iterable<int> start,
    required Iterable<bool> turnable,
  }) : cells = List.unmodifiable(cells),
       start = List.unmodifiable(start),
       turnable = List.unmodifiable(turnable);

  final int size;

  /// Each element's square; element 0 holds the spark.
  final List<(int, int)> cells;

  /// Each element's starting arrow direction.
  final List<int> start;

  /// Whether the player may turn each element.
  final List<bool> turnable;

  /// The first element along element [i]'s arrow, if any.
  int? next(int i, List<int> arrows) {
    final (dr, dc) = steps[arrows[i]];
    var (r, c) = cells[i];
    while (true) {
      r += dr;
      c += dc;
      if (r < 0 || c < 0 || r >= size || c >= size) return null;
      final hit = cells.indexOf((r, c));
      if (hit >= 0) return hit;
    }
  }

  /// The elements set off, in order, when the spark fires with [arrows]:
  /// each one sets off the first element its arrow points at, and the chain
  /// stops at an edge or an element already set off.
  List<int> chain(List<int> arrows) {
    final order = [0];
    while (true) {
      final n = next(order.last, arrows);
      if (n == null || order.contains(n)) return order;
      order.add(n);
    }
  }

  bool clears(List<int> arrows) => chain(arrows).length == cells.length;

  /// Every arrangement of the turnable arrows, for exhaustive checks.
  Iterable<List<int>> get arrangements sync* {
    final free = [
      for (var i = 0; i < cells.length; i++)
        if (turnable[i]) i,
    ];
    for (var code = 0; code < 1 << (2 * free.length); code++) {
      final arrows = [...start];
      for (final (k, i) in free.indexed) {
        arrows[i] = code >> (2 * k) & 3;
      }
      yield arrows;
    }
  }
}

final class ChainReactionDeck {
  ChainReactionDeck({required int seed, required this.tier})
    : boards = _generate(seed, tier);

  ChainReactionDeck.practice()
    : tier = ChainReactionTier.starter,
      boards = List.unmodifiable([
        ChainBoard(
          size: 3,
          cells: const [(0, 0), (0, 2), (2, 2)],
          start: const [1, 1, 0],
          turnable: const [false, true, false],
        ),
      ]);

  static const gameId = 'PRB14';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final ChainReactionTier tier;
  final List<ChainBoard> boards;

  static List<ChainBoard> _generate(int seed, ChainReactionTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  /// Lays a planted chain where each element points at the next, then turns
  /// some arrows away; the planted arrows prove the board can be cleared.
  static ChainBoard _build(SeededRandom random, ChainReactionTier tier) {
    final n = tier.size;
    outer:
    while (true) {
      final cells = [(random.next(n), random.next(n))];
      final arrows = <int>[];
      while (cells.length < tier.elements) {
        var placed = false;
        for (var tries = 0; tries < 30 && !placed; tries++) {
          final d = random.next(4);
          final distance = 1 + random.next(n - 1);
          final (r, c) = cells.last;
          final (dr, dc) = steps[d];
          final target = (r + dr * distance, c + dc * distance);
          if (target.$1 < 0 ||
              target.$2 < 0 ||
              target.$1 >= n ||
              target.$2 >= n) {
            continue;
          }
          if (cells.contains(target)) continue;
          cells.add(target);
          arrows.add(d);
          placed = true;
        }
        if (!placed) continue outer;
      }
      // The last element points anywhere; the chain ends there.
      arrows.add(random.next(4));
      final turnable = List.filled(tier.elements, false);
      final pool = [for (var i = 1; i < tier.elements - 1; i++) i];
      random.shuffle(pool);
      for (final i in pool.take(tier.turnable)) {
        turnable[i] = true;
      }
      final planted = ChainBoard(
        size: n,
        cells: cells,
        start: arrows,
        turnable: turnable,
      );
      if (!planted.clears(arrows)) continue;
      final start = [
        for (var i = 0; i < arrows.length; i++)
          turnable[i] ? (arrows[i] + 1 + random.next(3)) % 4 : arrows[i],
      ];
      final board = ChainBoard(
        size: n,
        cells: cells,
        start: start,
        turnable: turnable,
      );
      if (board.clears(start)) continue;
      return board;
    }
  }
}

final class ChainReactionRun implements RoundRun {
  ChainReactionRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const fireAction = '+';
  static const resetAction = 'c';
  static const editLimit = 200;
  static const _elementBase = 0x0C00;
  static String turnAction(int element) =>
      String.fromCharCode(_elementBase + element);

  final ChainReactionDeck deck;
  final _arrows = <int>[];
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  ChainBoard get board => deck.boards[round];
  List<int> get arrows => List.unmodifiable(_arrows);
  List<int> get chain => board.chain(_arrows);
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.boards.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && board.clears(_arrows);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == fireAction) return true;
    if (exhausted || action.length != 1) return false;
    if (action == resetAction) {
      return [
        for (var i = 0; i < _arrows.length; i++) _arrows[i] != board.start[i],
      ].any((changed) => changed);
    }
    final i = action.codeUnitAt(0) - _elementBase;
    return i >= 0 && i < _arrows.length && board.turnable[i];
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _reset();
      case fireAction:
        _reviewing = true;
        if (correct) _totalCorrect++;
      case resetAction:
        _edits++;
        _arrows.setAll(0, board.start);
      default:
        _edits++;
        final i = action.codeUnitAt(0) - _elementBase;
        _arrows[i] = (_arrows[i] + 1) % 4;
    }
    return true;
  }

  void _reset() {
    _arrows
      ..clear()
      ..addAll(board.start);
    _edits = 0;
  }
}
