import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum AssemblyGlyph { circle, square, diamond, triangle }

enum ShapeAssemblyTier {
  starter(4, 4, 3, 2),
  standard(5, 5, 4, 3),
  advanced(6, 6, 5, 4);

  const ShapeAssemblyTier(this.rounds, this.size, this.pieces, this.glyphs);
  final int rounds;
  final int size;
  final int pieces;
  final int glyphs;
}

typedef AssemblyCell = (int, int);
typedef AssemblyMark = ({AssemblyGlyph glyph, int color, int direction});

final class AssemblyPiece {
  AssemblyPiece(Map<AssemblyCell, AssemblyMark> cells)
    : cells = Map.unmodifiable(_normalize(cells));

  final Map<AssemblyCell, AssemblyMark> cells;

  AssemblyPiece rotate(int turns) {
    if (turns % 4 == 0) return this;
    return AssemblyPiece({
      for (final MapEntry(key: (row, col), :value) in cells.entries)
        switch (turns % 4) {
          1 => (col, -row),
          2 => (-row, -col),
          _ => (-col, row),
        }: (
          glyph: value.glyph,
          color: value.color,
          direction: value.glyph == AssemblyGlyph.triangle
              ? (value.direction + turns) % 4
              : 0,
        ),
    });
  }

  late final int width =
      cells.keys.map((cell) => cell.$2).reduce((a, b) => a > b ? a : b) + 1;
  late final int height =
      cells.keys.map((cell) => cell.$1).reduce((a, b) => a > b ? a : b) + 1;

  static Map<AssemblyCell, AssemblyMark> _normalize(
    Map<AssemblyCell, AssemblyMark> cells,
  ) {
    final top = cells.keys
        .map((cell) => cell.$1)
        .reduce((a, b) => a < b ? a : b);
    final left = cells.keys
        .map((cell) => cell.$2)
        .reduce((a, b) => a < b ? a : b);
    return {
      for (final MapEntry(key: (row, col), :value) in cells.entries)
        (row - top, col - left): value,
    };
  }
}

final class AssemblyPlacement {
  const AssemblyPlacement(this.row, this.column, this.turns);

  final int row;
  final int column;
  final int turns;

  Map<AssemblyCell, AssemblyMark> marks(AssemblyPiece original) => {
    for (final MapEntry(key: (r, c), :value)
        in original.rotate(turns).cells.entries)
      (row + r, column + c): value,
  };
}

final class ShapeAssemblyPanel {
  ShapeAssemblyPanel(
    this.tier,
    Map<AssemblyCell, AssemblyMark> target,
    Iterable<AssemblyPiece> pieces,
    Iterable<AssemblyPlacement> witness,
  ) : target = Map.unmodifiable(target),
      pieces = List.unmodifiable(pieces),
      witness = List.unmodifiable(witness);

  final ShapeAssemblyTier tier;
  final Map<AssemblyCell, AssemblyMark> target;
  final List<AssemblyPiece> pieces;
  final List<AssemblyPlacement> witness;

  bool matching(int index, AssemblyPlacement placement) => placement
      .marks(pieces[index])
      .entries
      .every((entry) => target[entry.key] == entry.value);
}

final class ShapeAssemblyDeck {
  ShapeAssemblyDeck({required int seed, required ShapeAssemblyTier tier})
    : panels = _generate(seed, tier);

  ShapeAssemblyDeck.practice()
    : panels = List.unmodifiable([
        _assemble(ShapeAssemblyTier.starter, SeededRandom(91)),
      ]);

  static const gameId = 'SPA06';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<ShapeAssemblyPanel> panels;

  static List<ShapeAssemblyPanel> _generate(int seed, ShapeAssemblyTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var index = 0; index < tier.rounds; index++) _assemble(tier, random),
    ]);
  }

  static ShapeAssemblyPanel _assemble(
    ShapeAssemblyTier tier,
    SeededRandom random,
  ) {
    final size = tier.size;
    final cells = [
      for (var r = 0; r < size; r++)
        for (var c = 0; c < size; c++) (r, c),
    ];
    final center = 1 + random.next(size - 2);
    final groups = List.generate(tier.pieces, (_) => <AssemblyCell>{});

    // The initial serpentine path gives each piece a connected seed region.
    final serpentine = [
      for (var row = 0; row < size; row++)
        for (var index = 0; index < size; index++)
          (row, (row + center).isEven ? index : size - 1 - index),
    ];
    for (final (position, cell) in serpentine.indexed) {
      groups[position * tier.pieces ~/ cells.length].add(cell);
    }
    for (var edit = 0; edit < size * 2; edit++) {
      final owner = random.next(groups.length);
      final cluster = groups[owner];
      if (cluster.length <= 3) continue;
      final cell = cluster.elementAt(random.next(cluster.length));
      final adjacent = _neighbors(cell).toSet();
      final targets = groups.indexed
          .where(
            (group) =>
                group.$1 != owner &&
                group.$2.length < 11 &&
                group.$2.any(adjacent.contains),
          )
          .toList();
      if (targets.isEmpty) continue;
      final remainder = {...cluster}..remove(cell);
      if (!_connected(remainder)) continue;
      cluster.remove(cell);
      targets[random.next(targets.length)].$2.add(cell);
    }

    final target = <AssemblyCell, AssemblyMark>{};
    for (final cell in cells) {
      final glyph = AssemblyGlyph.values[random.next(tier.glyphs)];
      target[cell] = (
        glyph: glyph,
        color: random.next(3),
        direction: glyph == AssemblyGlyph.triangle ? random.next(4) : 0,
      );
    }
    random.shuffle(groups);
    final pieces = <AssemblyPiece>[];
    final witness = <AssemblyPlacement>[];
    for (final group in groups) {
      final top = group.map((cell) => cell.$1).reduce((a, b) => a < b ? a : b);
      final left = group.map((cell) => cell.$2).reduce((a, b) => a < b ? a : b);
      final turns = 1 + random.next(3);
      pieces.add(
        AssemblyPiece({
          for (final cell in group) cell: target[cell]!,
        }).rotate(turns),
      );
      witness.add(AssemblyPlacement(top, left, 4 - turns));
    }
    return ShapeAssemblyPanel(tier, target, pieces, witness);
  }

  static Iterable<AssemblyCell> _neighbors(AssemblyCell cell) => [
    (cell.$1 - 1, cell.$2),
    (cell.$1 + 1, cell.$2),
    (cell.$1, cell.$2 - 1),
    (cell.$1, cell.$2 + 1),
  ];

  static bool _connected(Set<AssemblyCell> cells) {
    final stack = [cells.first];
    final seen = {cells.first};
    while (stack.isNotEmpty) {
      for (final next in _neighbors(stack.removeLast())) {
        if (cells.contains(next) && seen.add(next)) stack.add(next);
      }
    }
    return seen.length == cells.length;
  }
}

final class ShapeAssemblyRun implements RoundRun {
  ShapeAssemblyRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const rotateAction = 'r';
  static const removeAction = 'x';
  static const _anchorBase = 0x0600;
  static String selectAction(int index) => '$index';
  static String placeAction(int row, int column, int size) =>
      String.fromCharCode(_anchorBase + row * size + column);

  final ShapeAssemblyDeck deck;
  final _placed = <int, AssemblyPlacement>{};
  var _round = 0;
  var _covered = 0;
  var _total = 0;
  var _active = 0;
  var _turns = 0;
  var _reviewing = false;
  bool _rejected = false;

  ShapeAssemblyPanel get panel => deck.panels[round];
  Map<int, AssemblyPlacement> get placed => Map.unmodifiable(_placed);
  int get active => _active;
  int get turns => _turns;
  int get covered => _covered;
  int get total => _total;
  bool get rejected => _rejected;

  Map<AssemblyCell, AssemblyMark> get reconstructed => {
    for (final MapEntry(key: index, value: placement) in _placed.entries)
      ...placement.marks(panel.pieces[index]),
  };

  @override
  int get round => _round;
  @override
  int get roundCount => deck.panels.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && _placed.length == panel.pieces.length;
  @override
  int get points => total == 0 ? 0 : (100 * covered / total).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == rotateAction || action == checkAction) return true;
    if (action == removeAction) return _placed.containsKey(active);
    if (action.length != 1) return false;
    final piece = int.tryParse(action);
    if (piece != null) return piece < panel.pieces.length && piece != active;
    final offset = action.codeUnitAt(0) - _anchorBase;
    return offset >= 0 && offset < panel.tier.size * panel.tier.size;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    _rejected = false;
    switch (action) {
      case advanceAction:
        _round++;
        _placed.clear();
        _active = _turns = 0;
        _reviewing = false;
      case checkAction:
        _reviewing = true;
        _covered += reconstructed.length;
        _total += panel.target.length;
      case removeAction:
        _placed.remove(active);
      case rotateAction:
        _turns = (turns + 1) % 4;
      default:
        final index = int.tryParse(action);
        if (index == null) {
          _place(action.codeUnitAt(0) - _anchorBase);
        } else {
          _select(index);
        }
    }
    return true;
  }

  void _select(int index) {
    _active = index;
    _turns = _placed[index]?.turns ?? 0;
  }

  void _place(int offset) {
    final size = panel.tier.size;
    final position = AssemblyPlacement(offset ~/ size, offset % size, turns);
    final occupied = {
      for (final MapEntry(key: index, value: placement) in _placed.entries)
        if (index != active) ...placement.marks(panel.pieces[index]),
    };
    final cells = position.marks(panel.pieces[active]);
    if (!panel.matching(active, position) ||
        cells.keys.any(occupied.containsKey)) {
      _rejected = true;
      return;
    }
    _placed[active] = position;
    final next = panel.pieces.indexed
        .where((item) => !_placed.containsKey(item.$1))
        .firstOrNull;
    _select(next?.$1 ?? active);
  }
}
