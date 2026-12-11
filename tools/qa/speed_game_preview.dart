import 'package:cognivia/games/speed/color_rush_screen.dart';
import 'package:cognivia/games/speed/rapid_sorting_screen.dart';
import 'package:cognivia/games/speed/symbol_sprint_screen.dart';
import 'package:cognivia/games/speed/flash_compare_screen.dart';
import 'package:cognivia/games/speed/speed_decision_screen.dart';
import 'package:cognivia/games/speed/number_rush_screen.dart';
import 'package:cognivia/games/speed/direction_rush_screen.dart';
import 'package:cognivia/games/speed/reflex_switch_screen.dart';

import 'premium_game_preview.dart';

void main() => runPremiumGamePreview(
  configuredGame: const String.fromEnvironment(
    'QA_SPEED_GAME',
    defaultValue: 'SPD03',
  ),
  buildGame: (store, game) => switch (game) {
    'SPD03' => ColorRushScreen(initialSeed: 61, store: store),
    'SPD04' => RapidSortingScreen(initialSeed: 61, store: store),
    'SPD05' => SymbolSprintScreen(initialSeed: 61, store: store),
    'SPD06' => FlashCompareScreen(initialSeed: 61, store: store),
    'SPD07' => SpeedDecisionScreen(initialSeed: 61, store: store),
    'SPD08' => NumberRushScreen(initialSeed: 61, store: store),
    'SPD09' => DirectionRushScreen(initialSeed: 61, store: store),
    'SPD10' => ReflexSwitchScreen(initialSeed: 61, store: store),
    _ => throw ArgumentError.value(game, 'game', 'Unknown speed preview game'),
  },
);
