import 'package:cognivia/games/math/division_master_screen.dart';
import 'package:cognivia/games/math/number_balance_screen.dart';
import 'package:cognivia/games/math/equation_builder_screen.dart';
import 'package:cognivia/games/math/missing_number_screen.dart';
import 'package:cognivia/games/math/math_sprint_screen.dart';
import 'package:cognivia/games/math/fraction_match_screen.dart';
import 'package:cognivia/games/math/percentage_challenge_screen.dart';
import 'package:cognivia/games/math/estimation_screen.dart';
import 'package:cognivia/games/math/number_tower_screen.dart';
import 'package:cognivia/games/math/mental_arithmetic_screen.dart';
import 'package:cognivia/games/math/number_sorting_screen.dart';
import 'package:cognivia/games/math/target_number_screen.dart';
import 'package:cognivia/games/math/prime_hunter_screen.dart';
import 'package:cognivia/games/math/math_matrix_screen.dart';
import 'package:cognivia/games/math/ratio_puzzle_screen.dart';
import 'package:cognivia/games/math/arithmetic_path_screen.dart';
import 'package:cognivia/games/math/financial_math_screen.dart';

import 'premium_game_preview.dart';

void main() => runPremiumGamePreview(
  configuredGame: const String.fromEnvironment(
    'QA_MATH_GAME',
    defaultValue: 'MAT04',
  ),
  buildGame: (store, game) => switch (game) {
    'MAT04' => DivisionMasterScreen(initialSeed: 61, store: store),
    'MAT05' => NumberBalanceScreen(initialSeed: 61, store: store),
    'MAT06' => EquationBuilderScreen(initialSeed: 61, store: store),
    'MAT07' => MissingNumberScreen(initialSeed: 61, store: store),
    'MAT08' => MathSprintScreen(initialSeed: 61, store: store),
    'MAT09' => FractionMatchScreen(initialSeed: 61, store: store),
    'MAT10' => PercentageChallengeScreen(initialSeed: 61, store: store),
    'MAT11' => EstimationScreen(initialSeed: 61, store: store),
    'MAT12' => NumberTowerScreen(initialSeed: 61, store: store),
    'MAT13' => MentalArithmeticScreen(initialSeed: 61, store: store),
    'MAT14' => NumberSortingScreen(initialSeed: 61, store: store),
    'MAT15' => TargetNumberScreen(initialSeed: 61, store: store),
    'MAT16' => PrimeHunterScreen(initialSeed: 61, store: store),
    'MAT17' => MathMatrixScreen(initialSeed: 61, store: store),
    'MAT18' => RatioPuzzleScreen(initialSeed: 61, store: store),
    'MAT19' => ArithmeticPathScreen(initialSeed: 61, store: store),
    'MAT20' => FinancialMathScreen(initialSeed: 61, store: store),
    _ => throw ArgumentError.value(game, 'game', 'Unknown Math preview game'),
  },
);
