import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_database_native.dart'
    if (dart.library.js_interop) 'package:cognivia/core/storage/progress_database_web.dart';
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
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

void main() {
  if (!kDebugMode) {
    throw StateError('The premium game preview requires a debug build.');
  }
  WidgetsFlutterBinding.ensureInitialized();
  final store = MemorySqlStore.open(openProgressDatabase);
  final selected =
      Uri.base.queryParameters['game'] ??
      const String.fromEnvironment('QA_MEMORY_GAME');
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: cogniviaTheme(Brightness.light),
      darkTheme: cogniviaTheme(Brightness.dark),
      home: switch (selected) {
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
    ),
  );
}
