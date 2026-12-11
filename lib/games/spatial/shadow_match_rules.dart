import 'dart:math' as math;

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'cube_counting_rules.dart';

typedef ShadowCell = (int, int);

enum ShadowMatchTier {
  starter(6, 3, 2, CubeCountingTier.starter),
  standard(8, 4, 4, CubeCountingTier.standard),
  advanced(10, 5, 7, CubeCountingTier.advanced);

  const ShadowMatchTier(this.rounds, this.choices, this.lights, this.source);
  final int rounds;
  final int choices;
  final int lights;
  final CubeCountingTier source;
}

/// Direction of a shadow, measured in half-tile steps per cube of elevation.
final class ShadowLight {
  const ShadowLight(this.east, this.south);
  final int east;
  final int south;

  static const directions = [
    ShadowLight(1, 0),
    ShadowLight(0, 1),
    ShadowLight(1, 1),
    ShadowLight(-1, 1),
    ShadowLight(-1, -1),
    ShadowLight(2, -1),
    ShadowLight(1, 2),
  ];
}

final class CastShadow {
  CastShadow(Iterable<ShadowCell> shade) : shade = Set.unmodifiable(shade);

  final Set<ShadowCell> shade;
  late final String signature =
      (shade.map((cell) => cell.toString()).toList()..sort()).join(';');

  factory CastShadow.project(int side, List<int> heights, ShadowLight light) {
    final shade = <ShadowCell>{};
    for (final (index, height) in heights.indexed) {
      if (height == 0) continue;
      final column = index % side * 4;
      final row = index ~/ side * 4;
      final dx = light.east * 2;
      final dy = light.south * 2;
      final xMin = column + math.min(0, dx * height);
      final xMax = column + 4 + math.max(0, dx * height);
      final yMin = row + math.min(0, dy * height);
      final yMax = row + 4 + math.max(0, dy * height);

      // A tower casts its square base swept along the light direction.
      // The bounds on both axes and across the light vector enclose that sweep.
      final cross = dy * column - dx * row;
      final crossMin = cross + math.min(0, dy * 4) + math.min(0, -dx * 4);
      final crossMax = cross + math.max(0, dy * 4) + math.max(0, -dx * 4);
      for (var y = yMin ~/ 2; y < yMax ~/ 2; y++) {
        for (var x = xMin ~/ 2; x < xMax ~/ 2; x++) {
          final across = dy * (2 * x + 1) - dx * (2 * y + 1);
          if (across >= crossMin && across <= crossMax) shade.add((y, x));
        }
      }
    }
    return CastShadow(shade);
  }
}

final class ShadowFrame {
  ShadowFrame(this.side, Iterable<CastShadow> shadows) {
    var bottom = side * 2 - 1;
    var right = side * 2 - 1;
    for (final shadow in shadows) {
      for (final (r, c) in shadow.shade) {
        minRow = math.min(minRow, r);
        minColumn = math.min(minColumn, c);
        bottom = math.max(bottom, r);
        right = math.max(right, c);
      }
    }
    rows = bottom - minRow + 1;
    columns = right - minColumn + 1;
  }

  final int side;
  int minRow = 0;
  int minColumn = 0;
  late final int rows;
  late final int columns;

  Iterable<(int, int, int)> strips(CastShadow shadow) sync* {
    for (var r = 0; r < rows; r++) {
      var c = 0;
      while (c < columns) {
        if (!shadow.shade.contains((r + minRow, c + minColumn))) {
          c++;
          continue;
        }
        final from = c;
        while (c < columns &&
            shadow.shade.contains((r + minRow, c + minColumn))) {
          c++;
        }
        yield (r + 1, from + 1, c);
      }
    }
  }
}

final class ShadowMatchPuzzle implements ChoiceQuestion {
  ShadowMatchPuzzle(this.object, this.light, Iterable<CastShadow> choices)
    : choices = List.unmodifiable(choices);

  final CubeCountingPuzzle object;
  final ShadowLight light;
  final List<CastShadow> choices;
  late final CastShadow correct = CastShadow.project(
    object.side,
    object.heights,
    light,
  );
  late final ShadowFrame frame = ShadowFrame(object.side, choices);

  @override
  late final int answerIndex = choices.indexWhere(
    (projection) => projection.signature == correct.signature,
  );
  @override
  int get optionCount => choices.length;
}

final class ShadowMatchDeck {
  ShadowMatchDeck({required int seed, required ShadowMatchTier tier})
    : puzzles = _generate(seed, tier);

  ShadowMatchDeck.practice()
    : puzzles = List.unmodifiable([
        _build(
          CubeCountingPuzzle.practice,
          ShadowLight.directions[2],
          3,
          SeededRandom(29),
        ),
      ]);

  static const gameId = 'SPA09';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<ShadowMatchPuzzle> puzzles;

  static List<ShadowMatchPuzzle> _generate(int seed, ShadowMatchTier tier) {
    final source = CubeCountingDeck(seed: seed, tier: tier.source);
    final random = SeededRandom(seed);
    final beams = ShadowLight.directions.take(tier.lights).toList();
    random.shuffle(beams);
    return List.unmodifiable([
      for (final (index, object) in source.puzzles.indexed)
        _build(object, beams[index % beams.length], tier.choices, random),
    ]);
  }

  static ShadowMatchPuzzle _build(
    CubeCountingPuzzle object,
    ShadowLight beam,
    int choiceCount,
    SeededRandom random,
  ) {
    final side = object.side;
    final heights = object.heights;
    final projection = CastShadow.project(side, heights, beam);
    final choices = [projection];
    final viewed = {projection.signature};
    void add(CastShadow shadow) {
      if (choices.length < choiceCount && viewed.add(shadow.signature)) {
        choices.add(shadow);
      }
    }

    // Model directional and height-reading mistakes as physically possible shadows.
    final similar = [
      ShadowLight(beam.east * 2, beam.south * 2),
      if (beam.east != 0 && beam.south != 0) ShadowLight(beam.east, 0),
      if (beam.east != 0 && beam.south != 0) ShadowLight(0, beam.south),
      if (beam.east == 0) ShadowLight(1, beam.south),
      if (beam.south == 0) ShadowLight(beam.east, 1),
    ];
    random.shuffle(similar);
    add(CastShadow.project(side, heights, similar.first));
    final towerOrder = heights.indexed
        .where((tower) => tower.$2 > 0)
        .map((tower) => tower.$1)
        .toList();
    random.shuffle(towerOrder);
    for (final tower in towerOrder) {
      if (choices.length == choiceCount) break;
      final altered = [...heights];
      altered[tower] += 1;
      add(CastShadow.project(side, altered, beam));
    }
    for (final light in similar.skip(1)) {
      add(CastShadow.project(side, heights, light));
    }

    // Uniformly longer stacks extend the shadow along a nonzero light vector.
    for (var raise = 2; choices.length < choiceCount; raise++) {
      add(
        CastShadow.project(side, [
          for (final height in heights) height == 0 ? 0 : height + raise,
        ], beam),
      );
    }
    random.shuffle(choices);
    return ShadowMatchPuzzle(object, beam, choices);
  }
}

final class ShadowMatchRun extends ChoiceRun<ShadowMatchPuzzle> {
  ShadowMatchRun(this.deck) : super(deck.puzzles);

  static const inspectAction = 'h';
  static const scoreVersion = 1;

  final ShadowMatchDeck deck;
  var _inspecting = false;
  bool get inspecting => _inspecting;

  @override
  bool canApply(String action) =>
      action == inspectAction ? !reviewing : super.canApply(action);

  @override
  bool apply(String action) {
    if (action == inspectAction) {
      if (reviewing) return false;
      _inspecting = !_inspecting;
      return true;
    }
    final applied = super.apply(action);
    if (applied && action == ChoiceRun.advanceAction) _inspecting = false;
    return applied;
  }
}
