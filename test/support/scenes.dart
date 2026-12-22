import 'package:characters/characters.dart';
import 'package:cognivia/games/attention/difference_hunt_rules.dart';
import 'package:cognivia/games/attention/moving_target_rules.dart';
import 'package:cognivia/games/attention/trail_connect_rules.dart';
import 'package:cognivia/games/language/theme_search_rules.dart';
import 'package:cognivia/games/language/word_grid_rules.dart';
import 'package:cognivia/games/math/arithmetic_path_rules.dart';
import 'package:cognivia/games/math/number_tower_rules.dart';
import 'package:cognivia/games/spatial/block_construction_rules.dart';
import 'package:cognivia/games/spatial/block_editor.dart';
import 'package:cognivia/games/spatial/isometric_builder_rules.dart';
import 'package:cognivia/games/spatial/maze_navigation_rules.dart';
import 'package:cognivia/games/spatial/paper_folding_rules.dart';
import 'package:cognivia/games/spatial/shape_assembly_rules.dart';
import 'package:cognivia/games/spatial/tangram_rules.dart';
import 'package:cognivia/games/spatial/three_d_rotation_rules.dart';

/// Drawn scenes, moving ones and beats.
const sceneGames = [
  'LAN16',
  'LAN23',
  'MAT12',
  'MAT19',
  'ATT04',
  'ATT05',
  'ATT12',
  'SPA04',
  'SPA05',
  'SPA06',
  'SPA08',
  'SPA10',
  'SPA15',
  'SPA11',
  'SPA16',
];

/// Actions that solve the board of [run] from where it starts, with the
/// check that ends it.
List<String> solveScene(Object run) => switch (run) {
  WordGridRun() => [
    for (final word in run.board.words.take(run.tier.goal)) ...[
      for (final cell in wordPath(run.board, word))
        WordGridRun.cellAction(cell),
      WordGridRun.submitAction,
    ],
    WordGridRun.finishAction,
  ],
  ThemeSearchRun() => [
    for (final word in run.board.words) ...[
      ThemeSearchRun.cellAction(word.cells.first),
      ThemeSearchRun.cellAction(word.cells.last),
    ],
  ],
  NumberTowerRun() => _tower(run, spoil: false),
  ArithmeticPathRun() => [
    for (final cell in run.panel.witness.skip(1))
      ArithmeticPathRun.cellAction(cell),
    ArithmeticPathRun.checkAction,
  ],
  MovingTargetRun() => [
    ..._watched(run),
    for (final slot in run.puzzle.targetSlots) MovingTargetRun.pick(slot),
    MovingTargetRun.gradeAction,
  ],
  DifferenceHuntRun() => [
    for (final cell in run.puzzle.changes.keys) DifferenceHuntRun.pick(cell),
    DifferenceHuntRun.gradeAction,
  ],
  TrailConnectRun() => [
    for (final cell in run.board.path) TrailConnectRun.select(cell),
  ],
  PaperFoldingRun() => [
    for (final _ in run.puzzle.folds) PaperFoldingRun.foldAction,
    PaperFoldingRun.foldAction,
    for (final hole in run.puzzle.solution)
      PaperFoldingRun.markAction(hole, run.puzzle.size),
    PaperFoldingRun.checkAction,
  ],
  TangramRun() => [
    for (final at in run.panel.witness) ...[
      for (var turn = 0; turn < at.turns; turn++) TangramRun.rotateAction,
      if (at.flipped) TangramRun.reflectAction,
      TangramRun.anchorAction(at.row, at.column, run.panel.size),
      TangramRun.placeAction,
    ],
    TangramRun.checkAction,
  ],
  ShapeAssemblyRun() => [
    for (final at in run.panel.witness) ...[
      for (var turn = 0; turn < at.turns; turn++) ShapeAssemblyRun.rotateAction,
      ShapeAssemblyRun.placeAction(at.row, at.column, run.panel.tier.size),
    ],
    ShapeAssemblyRun.checkAction,
  ],
  ThreeDRotationRun() => [..._turns(run), ThreeDRotationRun.checkAction],
  BlockConstructionRun() => _blocks(run.puzzle.target.heights),
  IsometricBuilderRun() => _blocks(run.puzzle.target),
  MazeNavigationRun() => [
    for (var i = 1; i < run.maze.route.length; i++)
      MazeDirection.values
          .firstWhere(
            (way) =>
                run.maze.step(run.maze.route[i - 1], way) == run.maze.route[i],
          )
          .action,
  ],
  _ => throw ArgumentError('$run'),
};

/// Actions that end the board of [run] wrong.
List<String> spoilScene(Object run) => switch (run) {
  WordGridRun() => [
    for (final cell in wordPath(run.board, run.board.words.first))
      WordGridRun.cellAction(cell),
    WordGridRun.submitAction,
    WordGridRun.finishAction,
  ],
  ThemeSearchRun() => [...solveScene(run).take(4), ThemeSearchRun.finishAction],
  NumberTowerRun() => _tower(run, spoil: true),
  ArithmeticPathRun() => _detour(run),
  MovingTargetRun() => [
    ..._watched(run),
    ...run.puzzle.targetSlots.skip(1).map(MovingTargetRun.pick),
    MovingTargetRun.pick(
      [
        for (var i = 0; i < run.puzzle.slots; i++) i,
      ].firstWhere((i) => !run.puzzle.targetSlots.contains(i)),
    ),
    MovingTargetRun.gradeAction,
  ],
  DifferenceHuntRun() => [
    ...run.puzzle.changes.keys.skip(1).map(DifferenceHuntRun.pick),
    DifferenceHuntRun.pick(
      [
        for (var i = 0; i < run.puzzle.slots; i++) i,
      ].firstWhere((i) => !run.puzzle.changes.containsKey(i)),
    ),
    DifferenceHuntRun.gradeAction,
  ],
  TrailConnectRun() => [
    TrailConnectRun.select(run.board.path[1]),
    ...solveScene(run),
  ],
  PaperFoldingRun() => [
    ...solveScene(run).reversed.skip(2).toList().reversed,
    PaperFoldingRun.markAction(
      [
        for (var i = 0; i < run.puzzle.size; i++)
          for (var j = 0; j < run.puzzle.size; j++) (i, j),
      ].firstWhere((hole) => !run.puzzle.solution.contains(hole)),
      run.puzzle.size,
    ),
    PaperFoldingRun.checkAction,
  ],
  TangramRun() || ShapeAssemblyRun() => _half(run),
  ThreeDRotationRun() => [ThreeDRotationRun.checkAction],
  BlockConstructionRun() ||
  IsometricBuilderRun() => [...solveScene(run).take(3), '+'],
  MazeNavigationRun() => [
    ...solveScene(run).take(5),
    MazeNavigationRun.forfeitAction,
  ],
  _ => throw ArgumentError('$run'),
};

List<String> _blocks(List<int> heights) => [
  for (var layer = 1; heights.any((height) => height >= layer); layer++) ...[
    if (layer > 1) BlockEditor.layerAction(layer),
    for (final (i, height) in heights.indexed)
      if (height >= layer) BlockEditor.cellAction(i),
  ],
  '+',
];

List<String> _turns(ThreeDRotationRun run) {
  var frontier = [(run.orientation, <String>[])];
  while (true) {
    final reached = <(SpatialRotation, List<String>)>[];
    for (final (at, path) in frontier) {
      if (run.puzzle.matches(at)) return path;
      for (final axis in RotationAxis.values.take(run.puzzle.tier.axes)) {
        for (final positive in const [false, true]) {
          reached.add((
            at.turn(axis, positive ? 90 : -90),
            [...path, ThreeDRotationRun.turnAction(axis, positive: positive)],
          ));
        }
      }
    }
    frontier = reached;
  }
}

/// Up to the choice; '' waits for what runs by itself.
List<String> _watched(MovingTargetRun run) => [
  MovingTargetRun.startAction,
  if (run.mode == MovingTargetMode.motion)
    ''
  else ...[
    for (final _ in run.puzzle.swaps) MovingTargetRun.nextSwapAction,
    MovingTargetRun.selectAction,
  ],
];

/// Only the first piece.
List<String> _half(Object run) {
  final all = solveScene(run);
  final end = all.indexWhere(
    (action) => run is TangramRun
        ? action == TangramRun.placeAction
        : action.codeUnitAt(0) >= 0x0600,
  );
  return [...all.take(end + 1), '+'];
}

List<int> wordPath(WordGridBoard board, String word) {
  final letters = word.characters.toList();
  List<int>? walk(List<int> at) {
    if (at.length == letters.length) return at;
    for (var next = 0; next < board.letters.length; next++) {
      if (!at.contains(next) &&
          board.letters[next] == letters[at.length] &&
          (at.isEmpty || board.adjacent(at.last, next))) {
        if (walk([...at, next]) case final found?) return found;
      }
    }
    return null;
  }

  return walk([])!;
}

List<String> _tower(NumberTowerRun run, {required bool spoil}) {
  final panel = run.panel, used = <int>{};
  final picks = <int>[];
  for (final cell in panel.holes) {
    final tile = [for (var i = 0; i < panel.tiles.length; i++) i].firstWhere(
      (i) => !used.contains(i) && panel.tiles[i] == panel.solution[cell],
    );
    used.add(tile);
    picks.add(tile);
  }
  if (spoil) {
    picks[0] = [for (var i = 0; i < panel.tiles.length; i++) i].firstWhere(
      (i) =>
          !used.contains(i) &&
          panel.tiles[i] != panel.solution[panel.holes.first],
    );
  }
  return [
    for (final tile in picks) NumberTowerRun.tileAction(tile),
    NumberTowerRun.checkAction,
  ];
}

List<String> _detour(ArithmeticPathRun run) {
  final panel = run.panel, moves = panel.tier.moves;
  List<int>? walk(List<int> at) {
    if (at.length == moves + 1) {
      return at.last == panel.goal && panel.evaluate(at) == panel.total
          ? null
          : at;
    }
    for (final next in pathNeighbors(at.last, panel.tier.size)) {
      if (at.contains(next) || next == panel.goal && at.length != moves) {
        continue;
      }
      if (walk([...at, next]) case final found?) return found;
    }
    return null;
  }

  return [
    for (final cell in walk([panel.start])!.skip(1))
      ArithmeticPathRun.cellAction(cell),
    ArithmeticPathRun.checkAction,
  ];
}
