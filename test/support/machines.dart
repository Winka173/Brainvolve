import 'package:cognivia/games/problem_solving/bridge_builder_rules.dart';
import 'package:cognivia/games/problem_solving/chain_reaction_rules.dart';
import 'package:cognivia/games/problem_solving/circuit_puzzle_rules.dart';
import 'package:cognivia/games/problem_solving/flight_path_rules.dart';
import 'package:cognivia/games/problem_solving/flow_network_rules.dart';
import 'package:cognivia/games/problem_solving/gear_puzzle_rules.dart';
import 'package:cognivia/games/problem_solving/number_link_rules.dart';
import 'package:cognivia/games/problem_solving/pipe_connect_rules.dart';
import 'package:cognivia/games/problem_solving/resource_planner_rules.dart';
import 'package:cognivia/games/problem_solving/route_optimizer_rules.dart';
import 'package:cognivia/games/problem_solving/sliding_puzzle_rules.dart';
import 'package:cognivia/games/problem_solving/sokoban_rules.dart';
import 'package:cognivia/games/problem_solving/tower_hanoi_rules.dart';
import 'package:cognivia/games/problem_solving/traffic_control_rules.dart';
import 'package:cognivia/games/problem_solving/unblock_rules.dart';

/// Actions that solve the board of [run] from where it starts, the check
/// that ends it left out.
List<String> solveMachine(Object run) => switch (run) {
  HanoiRun() => _hanoi(run),
  PipeConnectRun() => _pipes(run),
  FlowNetworkRun() => [
    for (final path in run.puzzle.solution)
      for (final cell in path) FlowNetworkRun.cellAction(cell),
  ],
  NumberLinkRun() => [
    for (final path in run.puzzle.solution)
      for (final cell in path) NumberLinkRun.cellAction(cell),
  ],
  SokobanRun() => _sokoban(run),
  UnblockRun() => _unblock(run),
  SlidingPuzzleRun() => _sliding(run),
  ResourcePlannerRun() => _plan(run),
  RouteOptimizerRun() => [
    for (final place in _route(run.map).skip(1))
      RouteOptimizerRun.placeAction(place),
  ],
  BridgeBuilderRun() => _bridges(run),
  CircuitPuzzleRun() => [
    for (final (i, on) in CircuitPuzzleDeck.settings(
      run.circuit.switches,
    ).firstWhere(run.circuit.meets).indexed)
      if (on != run.on[i]) CircuitPuzzleRun.switchAction(i),
  ],
  TrafficControlRun() => [
    for (final phase in run.scenario.plans.first)
      TrafficControlRun.phaseAction(phase),
  ],
  GearPuzzleRun() => _gears(run),
  ChainReactionRun() => [
    for (final (i, arrow)
        in run.board.arrangements.firstWhere(run.board.clears).indexed)
      for (var n = 0; n < (arrow - run.arrows[i]) % 4; n++)
        ChainReactionRun.turnAction(i),
  ],
  FlightPathRun() => _flight(run),
  _ => throw ArgumentError('$run'),
};

/// Actions that leave the board of [run] ready to check and wrong.
List<String> spoilMachine(Object run) => switch (run) {
  ResourcePlannerRun() => [
    for (var door = 0; door < run.puzzle.doors.length; door++)
      ResourcePlannerRun.doorAction(door),
  ],
  RouteOptimizerRun() => [
    for (final place in _route(run.map, best: false).skip(1))
      RouteOptimizerRun.placeAction(place),
  ],
  BridgeBuilderRun() => [
    for (var n = 0; n < 2; n++) BridgeBuilderRun.linkAction(0),
    BridgeBuilderRun.linkAction(run.map.links.length - 1),
  ],
  _ => const [],
};

List<String> _hanoi(HanoiRun run) {
  final out = <String>[];
  void move(int disks, int from, int to) {
    if (disks == 0) return;
    final other = 3 - from - to;
    move(disks - 1, from, other);
    out.add(HanoiRun.command(from, to));
    move(disks - 1, other, to);
  }

  move(run.puzzle.disks, run.puzzle.start, run.puzzle.goal);
  return out;
}

List<String> _pipes(PipeConnectRun run) {
  final n = run.puzzle.size;
  final pipes = [...run.pipes], turns = List.filled(n * n, 0);
  bool place(int i) {
    if (i == n * n) return connected(pipes, n);
    final r = i ~/ n, c = i % n;
    for (var k = 0; k < 4; k++) {
      final p = pipes[i];
      final fits =
          (p & north != 0) == (r > 0 && pipes[i - n] & south != 0) &&
          (p & west != 0) == (c > 0 && pipes[i - 1] & east != 0) &&
          !(r == n - 1 && p & south != 0) &&
          !(c == n - 1 && p & east != 0);
      turns[i] = k;
      if (fits && place(i + 1)) return true;
      pipes[i] = turn(p);
    }
    return false;
  }

  place(0);
  return [
    for (final (i, k) in turns.indexed)
      for (var n = 0; n < k; n++) PipeConnectRun.turnAction(i),
  ];
}

/// Breadth first from [start]; the actions to a state that is [done].
List<String> _search<S>(
  S start,
  Object Function(S) key,
  bool Function(S) done,
  Iterable<(String, S)> Function(S) next,
) {
  final from = <Object, (Object, String)?>{key(start): null};
  var frontier = [start];
  while (frontier.isNotEmpty) {
    final reached = <S>[];
    for (final state in frontier) {
      if (done(state)) {
        final out = <String>[];
        for (var at = from[key(state)]; at != null; at = from[at.$1]) {
          out.add(at.$2);
        }
        return out.reversed.toList();
      }
      for (final (action, to) in next(state)) {
        if (from.containsKey(key(to))) continue;
        from[key(to)] = (key(state), action);
        reached.add(to);
      }
    }
    frontier = reached;
  }
  throw StateError('No way');
}

List<String> _sokoban(SokobanRun run) {
  final level = run.level;
  return _search<(int, Set<int>)>(
    (run.player, run.boxes),
    (s) =>
        (s.$2.toList()..sort()).fold<int>(s.$1, (key, box) => key * 64 + box),
    (s) => s.$2.every(level.goals.contains),
    (s) sync* {
      for (final move in Move.values) {
        final ahead = level.step(s.$1, move);
        if (level.walls.contains(ahead)) continue;
        if (!s.$2.contains(ahead)) {
          yield (SokobanRun.moveAction(move), (ahead, s.$2));
          continue;
        }
        final beyond = level.step(ahead, move);
        if (level.walls.contains(beyond) || s.$2.contains(beyond)) continue;
        yield (
          SokobanRun.moveAction(move),
          (
            ahead,
            {...s.$2}
              ..remove(ahead)
              ..add(beyond),
          ),
        );
      }
    },
  );
}

/// Pairs of select and slide; a block already selected is not chosen again.
List<String> _unblock(UnblockRun run) {
  final slides = _search<List<Block>>(run.blocks, boardKey, freed, (
    blocks,
  ) sync* {
    for (var i = 0; i < blocks.length; i++) {
      for (final by in const [-1, 1]) {
        if (!canSlide(blocks, i, by)) continue;
        yield (
          '$i ${by < 0 ? UnblockRun.backAction : UnblockRun.forwardAction}',
          [...blocks]..[i] = blocks[i].shifted(by),
        );
      }
    }
  });
  var selected = run.selected;
  final out = <String>[];
  for (final slide in slides) {
    final [block, action] = slide.split(' ');
    if (int.parse(block) != selected) {
      selected = int.parse(block);
      out.add(UnblockRun.selectAction(selected));
    }
    out.add(action);
  }
  return out;
}

List<String> _sliding(SlidingPuzzleRun run) {
  final n = run.puzzle.size;
  final path = <int>[];
  // Deepening search with the distance as its bound.
  bool go(Board board, int came, int left) {
    if (isSolved(board)) return true;
    if (manhattan(board, n) > left) return false;
    final gap = board.indexOf(0);
    for (final (dr, dc) in const [(0, 1), (1, 0), (0, -1), (-1, 0)]) {
      final r = gap ~/ n + dr, c = gap % n + dc;
      if (r < 0 || c < 0 || r >= n || c >= n || r * n + c == came) continue;
      final cell = r * n + c;
      final next = [...board]
        ..[gap] = board[cell]
        ..[cell] = 0;
      path.add(cell);
      if (go(next, gap, left - 1)) return true;
      path.removeLast();
    }
    return false;
  }

  for (var most = manhattan(run.board, n); !go(run.board, -1, most); most++) {}
  return [for (final cell in path) SlidingPuzzleRun.slideAction(cell)];
}

List<String> _plan(ResourcePlannerRun run) {
  final doors = run.puzzle.doors.length;
  final plan = List<int?>.filled(doors, null);
  bool give(int door) {
    if (door == doors) return run.puzzle.meets(plan);
    for (final helper in run.eligible(door)) {
      if (plan.where((h) => h == helper).length >=
          run.puzzle.helpers[helper].load) {
        continue;
      }
      plan[door] = helper;
      if (give(door + 1)) return true;
      plan[door] = null;
    }
    return false;
  }

  give(0);
  return [
    for (var door = 0; door < doors; door++)
      for (var n = 0; n <= run.eligible(door).indexOf(plan[door]!); n++)
        ResourcePlannerRun.doorAction(door),
  ];
}

List<int> _route(RouteMap map, {bool best = true}) {
  List<int>? walk(List<int> route) {
    if (route.last == map.goal) return map.best(route) == best ? route : null;
    for (final next in map.neighbours(route.last)) {
      if (route.contains(next)) continue;
      final found = walk([...route, next]);
      if (found != null) return found;
    }
    return null;
  }

  // A map may have one route only.
  return walk([map.start]) ?? _route(map);
}

List<String> _bridges(BridgeBuilderRun run) {
  final map = run.map;
  final counts = List.filled(map.links.length, 0);
  int degree(int island) => [
    for (final (k, link) in map.links.indexed)
      if (link.a == island || link.b == island) counts[k],
  ].fold(0, (sum, n) => sum + n);
  bool build(int k) {
    if (k == counts.length) return map.solves(counts);
    final link = map.links[k];
    for (var n = 0; n <= 2; n++) {
      counts[k] = n;
      if (degree(link.a) > map.needs[link.a] ||
          degree(link.b) > map.needs[link.b]) {
        break;
      }
      if (build(k + 1)) return true;
    }
    counts[k] = 0;
    return false;
  }

  build(0);
  return [
    for (final (k, count) in counts.indexed)
      for (var n = 0; n < count; n++) BridgeBuilderRun.linkAction(k),
  ];
}

List<String> _gears(GearPuzzleRun run) {
  final (teeth, idler) = run.puzzle.settings.firstWhere(
    (setting) => run.puzzle.meets(setting.$1, setting.$2),
  );
  return [
    for (final (slot, size) in teeth.indexed)
      for (var n = 0; n < (size - run.teeth[slot]) % gearSizes.length; n++)
        GearPuzzleRun.slotAction(slot),
    if (idler != run.idler) GearPuzzleRun.idlerAction,
  ];
}

List<String> _flight(FlightPathRun run) {
  final map = run.map;
  return _search<(List<Plane>, List<PlaneState>, int)>(
    (run.planes, run.states, map.turns),
    (s) => '${s.$1}${s.$2}${s.$3}',
    (s) => s.$2.every((state) => state == PlaneState.landed),
    (s) sync* {
      final (planes, states, left) = s;
      if (left == 0 || states.contains(PlaneState.crashed)) return;
      for (final (action, plane, by) in [
        (FlightPathRun.waitAction, null, 0),
        for (var i = 0; i < planes.length; i++)
          if (states[i] == PlaneState.flying) ...[
            (FlightPathRun.turnAction(i, right: false), i, -1),
            (FlightPathRun.turnAction(i, right: true), i, 1),
          ],
      ]) {
        final (next, now) = flightTurn(
          map,
          planes,
          states,
          plane: plane,
          turn: by,
        );
        yield (action, (next, now, left - 1));
      }
    },
  );
}
