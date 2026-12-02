import 'package:cognivia/games/attention/moving_target_screen.dart';
import 'package:cognivia/games/attention/difference_hunt_screen.dart';
import 'package:cognivia/games/attention/symbol_scanner_screen.dart';
import 'package:cognivia/games/attention/focus_shift_screen.dart';
import 'package:cognivia/games/attention/target_counting_screen.dart';
import 'package:cognivia/games/attention/ignore_noise_screen.dart';
import 'package:cognivia/games/attention/selective_attention_screen.dart';
import 'package:cognivia/games/attention/signal_watch_screen.dart';
import 'package:cognivia/games/attention/trail_connect_screen.dart';
import 'package:cognivia/games/attention/peripheral_focus_screen.dart';
import 'package:cognivia/games/attention/visual_filter_screen.dart';
import 'package:cognivia/games/attention/attention_switch_screen.dart';

import 'premium_game_preview.dart';

void main() => runPremiumGamePreview(
  configuredGame: const String.fromEnvironment(
    'QA_ATTENTION_GAME',
    defaultValue: 'ATT04',
  ),
  buildGame: (store, game) => switch (game) {
    'ATT04' => MovingTargetScreen(initialSeed: 61, store: store),
    'ATT05' => DifferenceHuntScreen(initialSeed: 61, store: store),
    'ATT06' => SymbolScannerScreen(initialSeed: 61, store: store),
    'ATT07' => FocusShiftScreen(initialSeed: 61, store: store),
    'ATT08' => TargetCountingScreen(initialSeed: 61, store: store),
    'ATT09' => IgnoreNoiseScreen(initialSeed: 61, store: store),
    'ATT10' => SelectiveAttentionScreen(initialSeed: 61, store: store),
    'ATT11' => SignalWatchScreen(initialSeed: 61, store: store),
    'ATT12' => TrailConnectScreen(initialSeed: 61, store: store),
    'ATT13' => PeripheralFocusScreen(initialSeed: 61, store: store),
    'ATT14' => VisualFilterScreen(initialSeed: 61, store: store),
    'ATT15' => AttentionSwitchScreen(initialSeed: 61, store: store),
    _ => throw ArgumentError.value(
      game,
      'game',
      'Unknown Attention preview game',
    ),
  },
);
