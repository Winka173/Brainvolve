import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

typedef TanVertex = (int, int);

enum TanKind {
  large([(0, 0), (4, 0), (0, 4)]),
  medium([(0, 0), (4, 0), (2, 2)]),
  square([(0, 0), (2, 0), (2, 2), (0, 2)]),
  parallelogram([(0, 0), (2, 0), (4, 2), (2, 2)]),
  small([(0, 0), (2, 0), (0, 2)]);

  const TanKind(this.vertices);
  final List<TanVertex> vertices;
}

enum TangramTier {
  starter(4, 5, [TanKind.square, TanKind.small, TanKind.small]),
  standard(5, 7, [
    TanKind.medium,
    TanKind.square,
    TanKind.parallelogram,
    TanKind.small,
    TanKind.small,
  ]),
  advanced(5, 9, [
    TanKind.large,
    TanKind.large,
    TanKind.medium,
    TanKind.square,
    TanKind.parallelogram,
    TanKind.small,
    TanKind.small,
  ]);

  const TangramTier(this.rounds, this.size, this.pieces);
  final int rounds;
  final int size;
  final List<TanKind> pieces;
}

final class TanShape {
  TanShape(TanKind kind, int turns, bool flipped)
    : vertices = _vertices(kind, turns, flipped);

  final List<TanVertex> vertices;
  late final int width = vertices
      .map((v) => v.$1)
      .reduce((a, b) => a > b ? a : b);
  late final int height = vertices
      .map((v) => v.$2)
      .reduce((a, b) => a > b ? a : b);
  late final List<(int, int, int)> triangles = [
    for (var row = 0; row < height; row++)
      for (var col = 0; col < width; col++)
        for (final (side, (x, y)) in const [
          (3, 1),
          (5, 3),
          (3, 5),
          (1, 3),
        ].indexed)
          if (_inside(6 * col + x, 6 * row + y)) (row, col, side),
  ];

  bool _inside(int x, int y) {
    final sides = [
      for (final (index, a) in vertices.indexed)
        _cross(a, vertices[(index + 1) % vertices.length], x, y),
    ];
    return sides.every((value) => value >= 0) ||
        sides.every((value) => value <= 0);
  }

  static int _cross(TanVertex a, TanVertex b, int x, int y) =>
      (b.$1 - a.$1) * (y - 6 * a.$2) - (b.$2 - a.$2) * (x - 6 * a.$1);

  static List<TanVertex> _vertices(TanKind kind, int turns, bool flipped) {
    final rotated = [
      for (final (rawX, y) in kind.vertices)
        switch ((turns % 4, flipped ? -rawX : rawX)) {
          (0, final x) => (x, y),
          (1, final x) => (-y, x),
          (2, final x) => (-x, -y),
          (_, final x) => (y, -x),
        },
    ];
    final minX = rotated
        .map((vertex) => vertex.$1)
        .reduce((a, b) => a < b ? a : b);
    final minY = rotated
        .map((vertex) => vertex.$2)
        .reduce((a, b) => a < b ? a : b);
    return List.unmodifiable([
      for (final (x, y) in rotated) (x - minX, y - minY),
    ]);
  }
}

final class TanPlacement {
  const TanPlacement(this.row, this.column, this.turns, this.flipped);

  final int row;
  final int column;
  final int turns;
  final bool flipped;

  TanShape shape(TanKind kind) => TanShape(kind, turns, flipped);

  BigInt? mask(TanKind kind, int size) {
    final oriented = shape(kind);
    if (row < 0 ||
        column < 0 ||
        row + oriented.height > size ||
        column + oriented.width > size) {
      return null;
    }
    var bits = BigInt.zero;
    for (final (r, c, side) in oriented.triangles) {
      bits |= BigInt.one << triangleIndex(row + r, column + c, side, size);
    }
    return bits;
  }
}

int triangleIndex(int row, int column, int side, int size) =>
    4 * (row * size + column) + side;

Iterable<(int, int, int)> tanTriangles(BigInt mask, int size) sync* {
  for (var index = 0; index < mask.bitLength; index++) {
    if ((mask & (BigInt.one << index)) == BigInt.zero) continue;
    final cell = index ~/ 4;
    yield (cell ~/ size, cell % size, index % 4);
  }
}

final class TangramPanel {
  TangramPanel(this.tier, this.target, Iterable<TanPlacement> witness)
    : witness = List.unmodifiable(witness);

  final TangramTier tier;
  final BigInt target;
  final List<TanPlacement> witness;
  int get size => tier.size;
  late final int targetArea = tanTriangles(target, size).length;
}

typedef _Candidate = ({TanPlacement placement, BigInt mask});

final class TangramDeck {
  TangramDeck({required int seed, required TangramTier tier})
    : panels = _generate(seed, tier);

  TangramDeck.practice()
    : panels = List.unmodifiable([
        _panel(TangramTier.starter, SeededRandom(61)),
      ]);

  static const gameId = 'SPA05';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  static final _placements = <(int, TanKind), List<_Candidate>>{};
  final List<TangramPanel> panels;

  static List<TangramPanel> _generate(int seed, TangramTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _panel(tier, random),
    ]);
  }

  static TangramPanel _panel(TangramTier tier, SeededRandom random) {
    final size = tier.size;
    for (var attempt = 0; attempt < 12; attempt++) {
      final witness = <TanPlacement>[];
      var target = BigInt.zero;
      var boundary = BigInt.zero;
      for (final piece in tier.pieces) {
        final candidates = _placements.putIfAbsent((
          size,
          piece,
        ), () => _candidateAnchors(size, piece));
        final start = random.next(candidates.length);
        _Candidate? chosen;
        for (var index = 0; index < candidates.length; index++) {
          final candidate = candidates[(start + index) % candidates.length];
          final touching =
              target == BigInt.zero ||
              (candidate.mask & boundary) != BigInt.zero;
          if (touching && (candidate.mask & target) == BigInt.zero) {
            chosen = candidate;
            break;
          }
        }
        if (chosen == null) break;
        witness.add(chosen.placement);
        target |= chosen.mask;
        boundary |= _neighbors(chosen.mask, size);
      }
      if (witness.length == tier.pieces.length) {
        return TangramPanel(tier, target, witness);
      }
    }
    throw StateError('Could not construct a connected Tangram silhouette.');
  }

  static List<_Candidate> _candidateAnchors(int size, TanKind kind) {
    final candidates = <_Candidate>[];
    final seen = <BigInt>{};
    for (var row = 0; row < size; row++) {
      for (var column = 0; column < size; column++) {
        for (var turns = 0; turns < 4; turns++) {
          for (final flipped
              in kind == TanKind.parallelogram
                  ? const [false, true]
                  : const [false]) {
            final placement = TanPlacement(row, column, turns, flipped);
            final mask = placement.mask(kind, size);
            if (mask != null && seen.add(mask)) {
              candidates.add((placement: placement, mask: mask));
            }
          }
        }
      }
    }
    return List.unmodifiable(candidates);
  }

  static BigInt _neighbors(BigInt mask, int size) {
    var bits = BigInt.zero;
    for (final (row, column, side) in tanTriangles(mask, size)) {
      bits |= BigInt.one << triangleIndex(row, column, (side + 1) % 4, size);
      bits |= BigInt.one << triangleIndex(row, column, (side + 3) % 4, size);
      final (r, c) = switch (side) {
        0 => (row - 1, column),
        1 => (row, column + 1),
        2 => (row + 1, column),
        _ => (row, column - 1),
      };
      if (r >= 0 && r < size && c >= 0 && c < size) {
        bits |= BigInt.one << triangleIndex(r, c, (side + 2) % 4, size);
      }
    }
    return bits;
  }
}

final class TangramRun implements RoundRun {
  TangramRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const rotateAction = 'r';
  static const reflectAction = 'f';
  static const placeAction = 'p';
  static const removeAction = 'x';
  static const _anchorBase = 0x0500;
  static String pieceAction(int index) => '$index';
  static String anchorAction(int row, int column, int size) =>
      String.fromCharCode(_anchorBase + row * size + column);

  final TangramDeck deck;
  final _placed = <int, TanPlacement>{};
  var _round = 0;
  var _active = 0;
  var _turns = 0;
  var _flipped = false;
  (int, int)? _anchor;
  var _covered = 0;
  var _total = 0;
  var _reviewing = false;

  TangramPanel get panel => deck.panels[round];
  int get active => _active;
  int get turns => _turns;
  bool get flipped => _flipped;
  Map<int, TanPlacement> get placed => Map.unmodifiable(_placed);
  TanKind get piece => panel.tier.pieces[active];
  TanPlacement? get trying => _anchor == null
      ? null
      : TanPlacement(_anchor!.$1, _anchor!.$2, turns, flipped);
  bool get fits => _fits();
  int get covered => _covered;
  int get total => _total;

  BigInt _occupied({int? except}) => _placed.entries
      .where((item) => item.key != except)
      .fold(
        BigInt.zero,
        (bits, item) =>
            bits | item.value.mask(panel.tier.pieces[item.key], panel.size)!,
      );

  bool _fits() {
    final mask = trying?.mask(piece, panel.size);
    return mask != null &&
        (mask & panel.target) == mask &&
        (mask & _occupied(except: active)) == BigInt.zero;
  }

  @override
  int get round => _round;
  @override
  int get roundCount => deck.panels.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && _occupied() == panel.target;
  @override
  int get points => total == 0 ? 0 : (100 * covered / total).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction || action == rotateAction) return true;
    if (action == reflectAction) return piece == TanKind.parallelogram;
    if (action == placeAction) return fits;
    if (action == removeAction) return _placed.containsKey(active);
    if (action.length != 1) return false;
    final index = int.tryParse(action);
    if (index != null) {
      return index < panel.tier.pieces.length && index != active;
    }
    final offset = action.codeUnitAt(0) - _anchorBase;
    return offset >= 0 && offset < panel.size * panel.size;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _placed.clear();
        _select(0);
        _reviewing = false;
      case checkAction:
        _covered += tanTriangles(_occupied(), panel.size).length;
        _total += panel.targetArea;
        _reviewing = true;
      case rotateAction:
        _turns = (turns + 1) % 4;
      case reflectAction:
        _flipped = !flipped;
      case placeAction:
        _placed[active] = trying!;
        final next = panel.tier.pieces.indexed
            .where((item) => !_placed.containsKey(item.$1))
            .firstOrNull;
        _select(next?.$1 ?? active);
      case removeAction:
        _placed.remove(active);
        _anchor = null;
      default:
        final piece = int.tryParse(action);
        if (piece != null) {
          _select(piece);
        } else {
          final cell = action.codeUnitAt(0) - _anchorBase;
          _anchor = (cell ~/ panel.size, cell % panel.size);
        }
    }
    return true;
  }

  void _select(int piece) {
    final prior = _placed[piece];
    _active = piece;
    _turns = prior?.turns ?? 0;
    _flipped = prior?.flipped ?? false;
    _anchor = null;
  }
}
