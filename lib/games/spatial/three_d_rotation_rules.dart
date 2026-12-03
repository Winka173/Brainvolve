import 'dart:math' as math;

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

typedef CubePosition = (int, int, int);
typedef SpatialPoint = (double, double, double);

enum RotationAxis { x, y, z }

enum ThreeDRotationTier {
  starter(6, 4, 1, 1, 12),
  standard(8, 6, 2, 2, 8),
  advanced(10, 8, 3, 3, 5);

  const ThreeDRotationTier(
    this.rounds,
    this.cubes,
    this.axes,
    this.minimumTurns,
    this.tolerance,
  );
  final int rounds;
  final int cubes;
  final int axes;
  final int minimumTurns;
  final int tolerance;
}

/// Unit quaternion. Apply successive world-axis turns from right to left.
final class SpatialRotation {
  const SpatialRotation(this.w, this.x, this.y, this.z);
  static const identity = SpatialRotation(1, 0, 0, 0);

  final double w;
  final double x;
  final double y;
  final double z;

  factory SpatialRotation.around(RotationAxis axis, double degrees) {
    final half = degrees * math.pi / 360;
    final s = math.sin(half);
    return SpatialRotation(
      math.cos(half),
      axis == RotationAxis.x ? s : 0,
      axis == RotationAxis.y ? s : 0,
      axis == RotationAxis.z ? s : 0,
    );
  }

  SpatialRotation operator *(SpatialRotation b) {
    final a = w * b.w - x * b.x - y * b.y - z * b.z;
    final i = w * b.x + x * b.w + y * b.z - z * b.y;
    final j = w * b.y - x * b.z + y * b.w + z * b.x;
    final k = w * b.z + x * b.y - y * b.x + z * b.w;
    final norm = math.sqrt(a * a + i * i + j * j + k * k);
    return SpatialRotation(a / norm, i / norm, j / norm, k / norm);
  }

  SpatialPoint transform(SpatialPoint point) {
    final (px, py, pz) = point;
    final tx = 2 * (y * pz - z * py);
    final ty = 2 * (z * px - x * pz);
    final tz = 2 * (x * py - y * px);
    return (
      px + w * tx + y * tz - z * ty,
      py + w * ty + z * tx - x * tz,
      pz + w * tz + x * ty - y * tx,
    );
  }

  double distance(SpatialRotation other) {
    final dot = (w * other.w + x * other.x + y * other.y + z * other.z).abs();
    return 360 / math.pi * math.acos(dot.clamp(0, 1));
  }

  SpatialRotation turn(RotationAxis axis, double degrees) =>
      SpatialRotation.around(axis, degrees) * this;

  CubePosition rotateCell(CubePosition point) {
    final (a, b, c) = transform((
      point.$1.toDouble(),
      point.$2.toDouble(),
      point.$3.toDouble(),
    ));
    return (a.round(), b.round(), c.round());
  }
}

String _signature(Iterable<CubePosition> points) {
  final ordered = points.map((point) => point.toString()).toList()..sort();
  return ordered.join(';');
}

String _basis(SpatialRotation rotation) => [
  rotation.rotateCell((1, 0, 0)),
  rotation.rotateCell((0, 1, 0)),
  rotation.rotateCell((0, 0, 1)),
].join(';');

List<(SpatialRotation, int)> _findOrientations(int axes) {
  final results = [(SpatialRotation.identity, 0)];
  final seen = {_basis(SpatialRotation.identity)};
  for (var index = 0; index < results.length; index++) {
    final (start, length) = results[index];
    for (final axis in RotationAxis.values.take(axes)) {
      for (final angle in [-90.0, 90.0]) {
        final next = start.turn(axis, angle);
        if (seen.add(_basis(next))) results.add((next, length + 1));
      }
    }
  }
  return List.unmodifiable(results);
}

final _turnGroups = List.generate(3, (index) => _findOrientations(index + 1));

final class ThreeDRotationPuzzle {
  ThreeDRotationPuzzle(this.tier, Iterable<CubePosition> cells, this.target)
    : cells = List.unmodifiable(cells);

  final ThreeDRotationTier tier;

  /// Center coordinates in half-cube units relative to the rotation pivot.
  final List<CubePosition> cells;
  final SpatialRotation target;

  late final List<SpatialRotation> equivalents = List.unmodifiable([
    for (final (orientation, _) in _turnGroups.last)
      if (signature(orientation) == signature(SpatialRotation.identity))
        target * orientation,
  ]);

  String signature(SpatialRotation rotation) =>
      _signature(cells.map(rotation.rotateCell));

  double error(SpatialRotation rotation) =>
      equivalents.map(rotation.distance).reduce(math.min);

  bool matches(SpatialRotation rotation) =>
      error(rotation) <= tier.tolerance + 1e-6;

  SpatialRotation snap(SpatialRotation rotation) {
    var closest = SpatialRotation.identity;
    var distance = rotation.distance(closest);
    for (final (candidate, _) in _turnGroups[tier.axes - 1]) {
      final next = rotation.distance(candidate);
      if (next < distance - 1e-6) {
        closest = candidate;
        distance = next;
      }
    }
    return closest;
  }
}

final class ThreeDRotationDeck {
  ThreeDRotationDeck({required int seed, required ThreeDRotationTier tier})
    : puzzles = _generate(seed, tier);

  ThreeDRotationDeck.practice()
    : puzzles = List.unmodifiable([
        ThreeDRotationPuzzle(ThreeDRotationTier.starter, [
          (-1, -2, 0),
          (1, -2, 0),
          (1, 0, 0),
          (1, 2, 0),
        ], SpatialRotation.around(RotationAxis.x, 90)),
      ]);

  static const gameId = 'SPA08';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<ThreeDRotationPuzzle> puzzles;

  static const _steps = <CubePosition>[
    (1, 0, 0),
    (-1, 0, 0),
    (0, 1, 0),
    (0, -1, 0),
    (0, 0, 1),
    (0, 0, -1),
  ];

  static List<ThreeDRotationPuzzle> _generate(
    int seed,
    ThreeDRotationTier tier,
  ) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final puzzles = <ThreeDRotationPuzzle>[];
    final previous = <String>{};
    while (puzzles.length < tier.rounds) {
      final cells = _center(_grow(tier.cubes, random));
      final start = _signature(cells);
      if (!previous.add(start)) continue;
      final target = _chooseTarget(cells, tier, random);
      if (target != null) {
        puzzles.add(ThreeDRotationPuzzle(tier, cells, target));
      }
    }
    return List.unmodifiable(puzzles);
  }

  static List<CubePosition> _grow(int count, SeededRandom random) {
    final cells = [(0, 0, 0)];
    while (cells.length < count) {
      final frontier = {
        for (final (x, y, z) in cells)
          for (final (dx, dy, dz) in _steps)
            if ((x + dx).abs() <= 2 &&
                (y + dy).abs() <= 2 &&
                (z + dz).abs() <= 2)
              (x + dx, y + dy, z + dz),
      }..removeAll(cells);
      cells.add(frontier.elementAt(random.next(frontier.length)));
    }
    return cells;
  }

  static List<CubePosition> _center(List<CubePosition> cells) {
    int midpoint(int Function(CubePosition) coordinate) {
      final positions = cells.map(coordinate);
      return positions.reduce(math.min) + positions.reduce(math.max);
    }

    final mx = midpoint((cell) => cell.$1);
    final my = midpoint((cell) => cell.$2);
    final mz = midpoint((cell) => cell.$3);
    return [
      for (final (x, y, z) in cells) (2 * x - mx, 2 * y - my, 2 * z - mz),
    ];
  }

  static SpatialRotation? _chooseTarget(
    List<CubePosition> cells,
    ThreeDRotationTier tier,
    SeededRandom random,
  ) {
    final seen = <String>{};
    final choices = <SpatialRotation>[];
    for (final (turn, length) in _turnGroups[tier.axes - 1]) {
      final firstVisit = seen.add(_signature(cells.map(turn.rotateCell)));
      if (firstVisit && length >= tier.minimumTurns) choices.add(turn);
    }
    return choices.isEmpty ? null : choices[random.next(choices.length)];
  }
}

final class ThreeDRotationRun implements RoundRun {
  ThreeDRotationRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const undoAction = 'u';
  static const snapAction = 's';
  static const resetAction = 'r';

  static String turnAction(RotationAxis axis, {required bool positive}) =>
      (axis.index * 2 + (positive ? 1 : 0)).toString();

  static const _gestureBase = 0x0800;
  static const gestureStep = 3.0;
  static const gestureLimit = 30;
  static const _gestureWidth = gestureLimit * 2 + 1;

  static String dragAction(int x, int y) => String.fromCharCode(
    _gestureBase + (x + gestureLimit) * _gestureWidth + y + gestureLimit,
  );

  static SpatialRotation drag(SpatialRotation rotation, int x, int y) =>
      rotation
          .turn(RotationAxis.x, x * gestureStep)
          .turn(RotationAxis.y, y * gestureStep);

  final ThreeDRotationDeck deck;
  final _moves = <SpatialRotation>[SpatialRotation.identity];
  var _round = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  ThreeDRotationPuzzle get puzzle => deck.puzzles[round];
  SpatialRotation get orientation => _moves.last;
  int get moveCount => _moves.length - 1;
  int get totalCorrect => _totalCorrect;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && puzzle.matches(orientation);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    switch (action) {
      case checkAction:
        return true;
      case undoAction || resetAction:
        return moveCount > 0;
      case snapAction:
        return orientation.distance(puzzle.snap(orientation)) > 1e-6;
    }
    if (action.length != 1) return false;
    final turn = int.tryParse(action);
    if (turn != null) return turn < 2 * puzzle.tier.axes;
    final delta = _gesture(action);
    return delta != null &&
        delta != (0, 0) &&
        (puzzle.tier.axes >= 2 || delta.$2 == 0);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _moves
          ..clear()
          ..add(SpatialRotation.identity);
        _reviewing = false;
      case checkAction:
        _reviewing = true;
        if (correct) _totalCorrect++;
      case undoAction:
        _moves.removeLast();
      case resetAction:
        _moves.add(SpatialRotation.identity);
      case snapAction:
        _moves.add(puzzle.snap(orientation));
      default:
        final turn = int.tryParse(action);
        if (turn == null) {
          final (x, y) = _gesture(action)!;
          _moves.add(drag(orientation, x, y));
        } else {
          _moves.add(
            orientation.turn(
              RotationAxis.values[turn ~/ 2],
              turn.isEven ? -90 : 90,
            ),
          );
        }
    }
    return true;
  }

  static (int, int)? _gesture(String action) {
    final value = action.codeUnitAt(0) - _gestureBase;
    if (value < 0 || value >= _gestureWidth * _gestureWidth) return null;
    return (
      value ~/ _gestureWidth - gestureLimit,
      value % _gestureWidth - gestureLimit,
    );
  }
}
