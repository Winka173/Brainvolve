import 'package:characters/characters.dart';
import 'package:cognivia/games/attention/difference_hunt_rules.dart';
import 'package:cognivia/games/attention/moving_target_rules.dart';
import 'package:cognivia/games/attention/trail_connect_rules.dart';
import 'package:cognivia/games/language/theme_search_rules.dart';
import 'package:cognivia/games/language/word_grid_rules.dart';
import 'package:cognivia/games/math/arithmetic_path_rules.dart';
import 'package:cognivia/games/math/number_tower_rules.dart';

/// Drawn scenes, moving ones and beats.
const sceneGames = [
  'LAN16',
  'LAN23',
  'MAT12',
  'MAT19',
  'ATT04',
  'ATT05',
  'ATT12',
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
  _ => throw ArgumentError('$run'),
};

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
