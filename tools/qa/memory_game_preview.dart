import 'package:cognivia/games/memory/object_recall_screen.dart';
import 'package:cognivia/games/memory/reverse_sequence_screen.dart';
import 'package:cognivia/games/memory/number_recall_screen.dart';
import 'package:cognivia/games/memory/color_recall_screen.dart';
import 'package:cognivia/games/memory/face_name_screen.dart';
import 'package:cognivia/games/memory/flash_memory_screen.dart';
import 'package:cognivia/games/memory/hidden_objects_screen.dart';
import 'package:cognivia/games/memory/memory_path_screen.dart';
import 'package:cognivia/games/memory/sound_memory_screen.dart';
import 'package:cognivia/games/memory/story_recall_screen.dart';
import 'package:cognivia/games/memory/word_recall_screen.dart';
import 'package:cognivia/games/memory/dual_memory_screen.dart';
import 'package:cognivia/games/memory/visual_snapshot_screen.dart';
import 'package:cognivia/games/memory/location_recall_screen.dart';
import 'package:cognivia/games/memory/memory_matrix_screen.dart';
import 'package:cognivia/games/memory/n_back_screen.dart';
import 'package:cognivia/games/memory/symbol_recall_screen.dart';

import 'premium_game_preview.dart';

void main() => runPremiumGamePreview(
  configuredGame: const String.fromEnvironment('QA_MEMORY_GAME'),
  buildGame: (store, game) => switch (game) {
    'MEM05' => NumberRecallScreen(initialSeed: 61, store: store),
    'MEM06' => ColorRecallScreen(initialSeed: 61, store: store),
    'MEM07' => FaceNameScreen(initialSeed: 61, store: store),
    'MEM08' => SoundMemoryScreen(initialSeed: 61, store: store),
    'MEM09' => MemoryPathScreen(initialSeed: 61, store: store),
    'MEM10' => HiddenObjectsScreen(initialSeed: 61, store: store),
    'MEM11' => FlashMemoryScreen(initialSeed: 61, store: store),
    'MEM12' => ReverseSequenceScreen(initialSeed: 61, store: store),
    'MEM13' => SymbolRecallScreen(initialSeed: 61, store: store),
    'MEM14' => StoryRecallScreen(initialSeed: 61, store: store),
    'MEM15' => WordRecallScreen(initialSeed: 61, store: store),
    'MEM16' => DualMemoryScreen(initialSeed: 61, store: store),
    'MEM17' => VisualSnapshotScreen(initialSeed: 61, store: store),
    'MEM18' => LocationRecallScreen(initialSeed: 61, store: store),
    'MEM19' => MemoryMatrixScreen(initialSeed: 61, store: store),
    'MEM20' => NBackScreen(initialSeed: 61, store: store),
    _ => ObjectRecallScreen(initialSeed: 61, store: store),
  },
);
