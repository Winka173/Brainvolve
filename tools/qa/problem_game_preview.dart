import 'package:cognivia/games/problem_solving/pipe_connect_screen.dart';
import 'package:cognivia/games/problem_solving/flow_network_screen.dart';
import 'package:cognivia/games/problem_solving/sokoban_screen.dart';
import 'package:cognivia/games/problem_solving/unblock_screen.dart';
import 'package:cognivia/games/problem_solving/resource_planner_screen.dart';
import 'package:cognivia/games/problem_solving/route_optimizer_screen.dart';
import 'package:cognivia/games/problem_solving/bridge_builder_screen.dart';
import 'package:cognivia/games/problem_solving/circuit_puzzle_screen.dart';
import 'package:cognivia/games/problem_solving/sliding_puzzle_screen.dart';
import 'package:cognivia/games/problem_solving/traffic_control_screen.dart';
import 'package:cognivia/games/problem_solving/gear_puzzle_screen.dart';
import 'package:cognivia/games/problem_solving/chain_reaction_screen.dart';
import 'package:cognivia/games/problem_solving/limited_moves_screen.dart';

import 'premium_game_preview.dart';

void main() => runPremiumGamePreview(
  configuredGame: const String.fromEnvironment(
    'QA_PROBLEM_GAME',
    defaultValue: 'PRB03',
  ),
  buildGame: (store, game) => switch (game) {
    'PRB03' => PipeConnectScreen(initialSeed: 61, store: store),
    'PRB04' => FlowNetworkScreen(initialSeed: 61, store: store),
    'PRB05' => SokobanScreen(initialSeed: 61, store: store),
    'PRB06' => UnblockScreen(initialSeed: 61, store: store),
    'PRB07' => ResourcePlannerScreen(initialSeed: 61, store: store),
    'PRB08' => RouteOptimizerScreen(initialSeed: 61, store: store),
    'PRB09' => BridgeBuilderScreen(initialSeed: 61, store: store),
    'PRB10' => CircuitPuzzleScreen(initialSeed: 61, store: store),
    'PRB11' => SlidingPuzzleScreen(initialSeed: 61, store: store),
    'PRB12' => TrafficControlScreen(initialSeed: 61, store: store),
    'PRB13' => GearPuzzleScreen(initialSeed: 61, store: store),
    'PRB14' => ChainReactionScreen(initialSeed: 61, store: store),
    'PRB15' => LimitedMovesScreen(initialSeed: 61, store: store),
    _ => throw ArgumentError.value(
      game,
      'game',
      'Unknown problem preview game',
    ),
  },
);
