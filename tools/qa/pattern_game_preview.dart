import 'package:cognivia/games/patterns/color_pattern_screen.dart';
import 'package:cognivia/games/patterns/rhythm_pattern_screen.dart';
import 'package:cognivia/games/patterns/symmetry_screen.dart';
import 'package:cognivia/games/patterns/pattern_completion_screen.dart';
import 'package:cognivia/games/patterns/mosaic_match_screen.dart';
import 'package:cognivia/games/patterns/fractal_pattern_screen.dart';
import 'package:cognivia/games/patterns/tile_pattern_screen.dart';
import 'package:cognivia/games/patterns/visual_analogy_screen.dart';
import 'package:cognivia/games/patterns/grid_transformation_screen.dart';
import 'package:cognivia/games/patterns/hidden_rule_screen.dart';
import 'package:cognivia/games/patterns/pattern_sorting_screen.dart';
import 'package:cognivia/games/patterns/sequence_evolution_screen.dart';
import 'package:cognivia/games/patterns/multi_attribute_screen.dart';

import 'premium_game_preview.dart';

void main() => runPremiumGamePreview(
  configuredGame: const String.fromEnvironment(
    'QA_PATTERN_GAME',
    defaultValue: 'PAT03',
  ),
  buildGame: (store, game) => switch (game) {
    'PAT03' => ColorPatternScreen(initialSeed: 61, store: store),
    'PAT04' => RhythmPatternScreen(initialSeed: 61, store: store),
    'PAT05' => SymmetryScreen(initialSeed: 61, store: store),
    'PAT06' => PatternCompletionScreen(initialSeed: 61, store: store),
    'PAT07' => MosaicMatchScreen(initialSeed: 61, store: store),
    'PAT08' => FractalPatternScreen(initialSeed: 61, store: store),
    'PAT09' => TilePatternScreen(initialSeed: 61, store: store),
    'PAT10' => VisualAnalogyScreen(initialSeed: 61, store: store),
    'PAT11' => GridTransformationScreen(initialSeed: 61, store: store),
    'PAT12' => HiddenRuleScreen(initialSeed: 61, store: store),
    'PAT13' => PatternSortingScreen(initialSeed: 61, store: store),
    'PAT14' => SequenceEvolutionScreen(initialSeed: 61, store: store),
    'PAT15' => MultiAttributeScreen(initialSeed: 61, store: store),
    _ => throw ArgumentError.value(
      game,
      'game',
      'Unknown pattern preview game',
    ),
  },
);
