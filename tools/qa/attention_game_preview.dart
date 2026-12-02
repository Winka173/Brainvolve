import 'package:cognivia/games/attention/moving_target_screen.dart';

import 'premium_game_preview.dart';

void main() => runPremiumGamePreview(
  configuredGame: const String.fromEnvironment(
    'QA_ATTENTION_GAME',
    defaultValue: 'ATT04',
  ),
  buildGame: (store, game) => switch (game) {
    'ATT04' => MovingTargetScreen(initialSeed: 61, store: store),
    _ => throw ArgumentError.value(
      game,
      'game',
      'Unknown Attention preview game',
    ),
  },
);
