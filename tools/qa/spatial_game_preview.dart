import 'package:cognivia/games/spatial/mirror_image_screen.dart';
import 'package:cognivia/games/spatial/paper_folding_screen.dart';
import 'package:cognivia/games/spatial/tangram_screen.dart';
import 'package:cognivia/games/spatial/shape_assembly_screen.dart';
import 'package:cognivia/games/spatial/perspective_match_screen.dart';
import 'package:cognivia/games/spatial/three_d_rotation_screen.dart';
import 'package:cognivia/games/spatial/shadow_match_screen.dart';
import 'package:cognivia/games/spatial/block_construction_screen.dart';
import 'package:cognivia/games/spatial/maze_navigation_screen.dart';
import 'package:cognivia/games/spatial/object_orientation_screen.dart';
import 'package:cognivia/games/spatial/spatial_grid_screen.dart';
import 'package:cognivia/games/spatial/shape_transformation_screen.dart';
import 'package:cognivia/games/spatial/isometric_builder_screen.dart';

import 'premium_game_preview.dart';

void main() => runPremiumGamePreview(
  configuredGame: const String.fromEnvironment(
    'QA_SPATIAL_GAME',
    defaultValue: 'SPA03',
  ),
  buildGame: (store, game) => switch (game) {
    'SPA03' => MirrorImageScreen(initialSeed: 61, store: store),
    'SPA04' => PaperFoldingScreen(initialSeed: 61, store: store),
    'SPA05' => TangramScreen(initialSeed: 61, store: store),
    'SPA06' => ShapeAssemblyScreen(initialSeed: 61, store: store),
    'SPA07' => PerspectiveMatchScreen(initialSeed: 61, store: store),
    'SPA08' => ThreeDRotationScreen(initialSeed: 61, store: store),
    'SPA09' => ShadowMatchScreen(initialSeed: 61, store: store),
    'SPA10' => BlockConstructionScreen(initialSeed: 61, store: store),
    'SPA11' => MazeNavigationScreen(initialSeed: 61, store: store),
    'SPA12' => ObjectOrientationScreen(initialSeed: 61, store: store),
    'SPA13' => SpatialGridScreen(initialSeed: 61, store: store),
    'SPA14' => ShapeTransformationScreen(initialSeed: 61, store: store),
    'SPA15' => IsometricBuilderScreen(initialSeed: 61, store: store),
    _ => throw ArgumentError.value(
      game,
      'game',
      'Unknown spatial preview game',
    ),
  },
);
