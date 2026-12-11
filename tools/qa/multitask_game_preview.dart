import 'package:cognivia/games/multitasking/split_attention_screen.dart';
import 'package:cognivia/games/multitasking/air_traffic_screen.dart';
import 'package:cognivia/games/multitasking/train_dispatcher_screen.dart';
import 'package:cognivia/games/multitasking/kitchen_manager_screen.dart';
import 'package:cognivia/games/multitasking/dual_arithmetic_screen.dart';
import 'package:cognivia/games/multitasking/signal_manager_screen.dart';
import 'package:cognivia/games/multitasking/memory_reaction_screen.dart';
import 'package:cognivia/games/multitasking/control_center_screen.dart';

import 'premium_game_preview.dart';

void main() => runPremiumGamePreview(
  configuredGame: const String.fromEnvironment(
    'QA_MULTITASK_GAME',
    defaultValue: 'MUL02',
  ),
  buildGame: (store, game) => switch (game) {
    'MUL02' => SplitAttentionScreen(initialSeed: 61, store: store),
    'MUL03' => AirTrafficScreen(initialSeed: 61, store: store),
    'MUL04' => TrainDispatcherScreen(initialSeed: 61, store: store),
    'MUL05' => KitchenManagerScreen(initialSeed: 61, store: store),
    'MUL06' => DualArithmeticScreen(initialSeed: 61, store: store),
    'MUL07' => SignalManagerScreen(initialSeed: 61, store: store),
    'MUL08' => MemoryReactionScreen(initialSeed: 61, store: store),
    'MUL10' => ControlCenterScreen(initialSeed: 61, store: store),
    _ => throw ArgumentError.value(
      game,
      'game',
      'Unknown multitask preview game',
    ),
  },
);
