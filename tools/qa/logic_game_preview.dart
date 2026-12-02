import 'package:cognivia/games/logic/symbol_sequence_screen.dart';
import 'package:cognivia/games/logic/truth_lies_screen.dart';
import 'package:cognivia/games/logic/constraint_puzzle_screen.dart';
import 'package:cognivia/games/logic/code_breaker_screen.dart';
import 'package:cognivia/games/logic/balance_logic_screen.dart';
import 'package:cognivia/games/logic/order_puzzle_screen.dart';
import 'package:cognivia/games/logic/deduction_cards_screen.dart';
import 'package:cognivia/games/logic/boolean_challenge_screen.dart';
import 'package:cognivia/games/logic/logic_gates_screen.dart';
import 'package:cognivia/games/logic/set_theory_screen.dart';
import 'package:cognivia/games/logic/shape_deduction_screen.dart';
import 'package:cognivia/games/logic/river_crossing_screen.dart';
import 'package:cognivia/games/logic/knights_tour_screen.dart';
import 'package:cognivia/games/logic/domino_logic_screen.dart';
import 'package:cognivia/games/logic/rule_discovery_screen.dart';
import 'package:cognivia/games/logic/detective_logic_screen.dart';

import 'premium_game_preview.dart';

void main() => runPremiumGamePreview(
  configuredGame: const String.fromEnvironment(
    'QA_LOGIC_GAME',
    defaultValue: 'LOG03',
  ),
  buildGame: (store, game) => switch (game) {
    'LOG03' => SymbolSequenceScreen(initialSeed: 61, store: store),
    'LOG05' => TruthLiesScreen(initialSeed: 61, store: store),
    'LOG07' => ConstraintPuzzleScreen(initialSeed: 61, store: store),
    'LOG08' => CodeBreakerScreen(initialSeed: 61, store: store),
    'LOG09' => BalanceLogicScreen(initialSeed: 61, store: store),
    'LOG10' => OrderPuzzleScreen(initialSeed: 61, store: store),
    'LOG11' => DeductionCardsScreen(initialSeed: 61, store: store),
    'LOG12' => BooleanChallengeScreen(initialSeed: 61, store: store),
    'LOG13' => LogicGatesScreen(initialSeed: 61, store: store),
    'LOG14' => SetTheoryScreen(initialSeed: 61, store: store),
    'LOG15' => ShapeDeductionScreen(initialSeed: 61, store: store),
    'LOG16' => RiverCrossingScreen(initialSeed: 61, store: store),
    'LOG17' => KnightsTourScreen(initialSeed: 61, store: store),
    'LOG18' => DominoLogicScreen(initialSeed: 61, store: store),
    'LOG19' => RuleDiscoveryScreen(initialSeed: 61, store: store),
    'LOG20' => DetectiveLogicScreen(initialSeed: 61, store: store),
    _ => throw ArgumentError.value(game, 'game', 'Unknown Logic preview game'),
  },
);
