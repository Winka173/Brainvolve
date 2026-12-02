import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum MatrixShape { circle, square, triangle, diamond }

enum MatrixTexture { outline, stripes, dots, solid }

typedef MatrixTile = ({MatrixShape shape, MatrixTexture texture});

enum MemoryMatrixTier {
  starter(4, 3, 3, 2, 8000),
  standard(5, 4, 5, 3, 7000),
  advanced(6, 5, 7, 4, 6000);

  const MemoryMatrixTier(
    this.rounds,
    this.side,
    this.tiles,
    this.attributes,
    this.exposureMs,
  );

  final int rounds;
  final int side;
  final int tiles;
  final int attributes;
  final int exposureMs;
}

final class MemoryMatrixBoard {
  const MemoryMatrixBoard._(this.side, this.attributes, this.tiles);

  final int side;
  final int attributes;
  final Map<int, MatrixTile> tiles;
}

final class MemoryMatrixDeck {
  MemoryMatrixDeck({required int seed, required MemoryMatrixTier tier})
    : exposure = Duration(milliseconds: tier.exposureMs),
      boards = _generate(seed, tier);

  const MemoryMatrixDeck.practice()
    : exposure = const Duration(seconds: 10),
      boards = const [
        MemoryMatrixBoard._(3, 2, {
          1: (shape: MatrixShape.circle, texture: MatrixTexture.stripes),
          4: (shape: MatrixShape.square, texture: MatrixTexture.stripes),
          7: (shape: MatrixShape.circle, texture: MatrixTexture.outline),
        }),
      ];

  static const gameId = 'MEM19';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final Duration exposure;
  final List<MemoryMatrixBoard> boards;

  static List<MemoryMatrixBoard> _generate(int seed, MemoryMatrixTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List<MemoryMatrixBoard>.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _board(random, tier),
    ]);
  }

  static MemoryMatrixBoard _board(SeededRandom random, MemoryMatrixTier tier) {
    final cells = List.generate(tier.side * tier.side, (index) => index);
    final shapes = MatrixShape.values.take(tier.attributes).toList();
    final textures = MatrixTexture.values.take(tier.attributes).toList();
    random.shuffle(cells);
    random.shuffle(shapes);
    random.shuffle(textures);
    final tiles = [
      (shape: shapes[0], texture: textures[0]),
      (shape: shapes[0], texture: textures[1]),
      (shape: shapes[1], texture: textures[0]),
      for (var index = 2; index < tier.attributes; index++)
        (shape: shapes[index], texture: textures[index]),
      for (var index = tier.attributes + 1; index < tier.tiles; index++)
        (
          shape: shapes[random.next(shapes.length)],
          texture: textures[random.next(textures.length)],
        ),
    ];
    random.shuffle(tiles);
    return MemoryMatrixBoard._(
      tier.side,
      tier.attributes,
      Map.unmodifiable({
        for (final (index, tile) in tiles.indexed) cells[index]: tile,
      }),
    );
  }
}

enum MemoryMatrixPhase { study, positions, shapes, textures, review }

final class MemoryMatrixRun implements RoundRun {
  MemoryMatrixRun(this.deck);

  static const scoreVersion = 1;
  static const hideAction = '!';
  static const nextLayerAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final MemoryMatrixDeck deck;
  final _marks = <int>{};
  final _shapes = <int, MatrixShape>{};
  final _textures = <int, MatrixTexture>{};
  var _hits = 0;
  var _round = 0;
  var _phase = MemoryMatrixPhase.study;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.boards.length;
  @override
  int get points => (100 * hits / opportunities).round();
  @override
  bool get reviewing => phase == MemoryMatrixPhase.review;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && roundHits == board.tiles.length;

  MemoryMatrixPhase get phase => _phase;
  MemoryMatrixBoard get board => deck.boards[_round];
  Set<int> get marks => Set.unmodifiable(_marks);
  Map<int, MatrixShape> get shapes => Map.unmodifiable(_shapes);
  Map<int, MatrixTexture> get textures => Map.unmodifiable(_textures);
  int get hits => _hits;
  int get opportunities =>
      deck.boards.fold(0, (total, item) => total + item.tiles.length);
  int get positionHits => _marks.where(board.tiles.containsKey).length;
  int get roundHits => board.tiles.entries.where((entry) {
    return _shapes[entry.key] == entry.value.shape &&
        _textures[entry.key] == entry.value.texture;
  }).length;

  int get filled => switch (phase) {
    MemoryMatrixPhase.positions => _marks.length,
    MemoryMatrixPhase.shapes => _shapes.length,
    MemoryMatrixPhase.textures => _textures.length,
    _ => 0,
  };

  static String mark(int cell) => cell.toRadixString(36);
  static String setAttribute(int cell, int value) => '${mark(cell)}$value';

  int? _cell(String input) {
    final value = int.tryParse(input, radix: 36);
    return value != null &&
            value >= 0 &&
            value < board.side * board.side &&
            mark(value) == input
        ? value
        : null;
  }

  bool _canMark(String action) {
    final cell = _cell(action);
    return cell != null &&
        (_marks.contains(cell) || _marks.length < board.tiles.length);
  }

  bool _canSet(String action, int? Function(int) selected) {
    if (action.length != 2) return false;
    final cell = _cell(action[0]);
    final value = int.tryParse(action[1]);
    return cell != null &&
        _marks.contains(cell) &&
        value != null &&
        value >= 0 &&
        value < board.attributes &&
        setAttribute(cell, value) == action &&
        selected(cell) != value;
  }

  @override
  bool canApply(String action) => switch (phase) {
    MemoryMatrixPhase.study => action == hideAction,
    MemoryMatrixPhase.review => action == advanceAction && !complete,
    _ when action == nextLayerAction => filled == board.tiles.length,
    MemoryMatrixPhase.positions => _canMark(action),
    MemoryMatrixPhase.shapes => _canSet(action, (cell) => _shapes[cell]?.index),
    MemoryMatrixPhase.textures => _canSet(
      action,
      (cell) => _textures[cell]?.index,
    ),
  };

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case hideAction:
        _phase = MemoryMatrixPhase.positions;
      case nextLayerAction:
        _next();
      case advanceAction:
        _round++;
        _phase = MemoryMatrixPhase.study;
        _marks.clear();
        _shapes.clear();
        _textures.clear();
      default:
        final cell = _cell(action[0])!;
        switch (phase) {
          case MemoryMatrixPhase.positions:
            if (!_marks.remove(cell)) _marks.add(cell);
          case MemoryMatrixPhase.shapes:
            _shapes[cell] = MatrixShape.values[int.parse(action[1])];
          case MemoryMatrixPhase.textures:
            _textures[cell] = MatrixTexture.values[int.parse(action[1])];
          case MemoryMatrixPhase.study || MemoryMatrixPhase.review:
            throw StateError('Memory Matrix layer accepts no attribute.');
        }
    }
    return true;
  }

  void _next() {
    if (phase == MemoryMatrixPhase.textures) _hits += roundHits;
    _phase = switch (phase) {
      MemoryMatrixPhase.positions => MemoryMatrixPhase.shapes,
      MemoryMatrixPhase.shapes => MemoryMatrixPhase.textures,
      MemoryMatrixPhase.textures => MemoryMatrixPhase.review,
      _ => throw StateError('Memory Matrix layer cannot advance.'),
    };
  }
}
