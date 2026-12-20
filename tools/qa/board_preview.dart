// Debug-only preview of any premium-factory game inside the same skill
// scope as the app, for board visual checks: ?game=LOG04&dark=1&vi=1
import 'package:cognivia/app/premium_games.dart';
import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/design/skill_palette.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:cognivia/games/attention/color_conflict_screen.dart';
import 'package:cognivia/games/language/word_builder_screen.dart';
import 'package:cognivia/games/logic/logic_grid_screen.dart';
import 'package:cognivia/games/logic/mini_sudoku_screen.dart';
import 'package:cognivia/games/math/quick_addition_screen.dart';
import 'package:cognivia/games/memory/card_match_screen.dart';
import 'package:cognivia/games/memory/memory_grid_screen.dart';
import 'package:cognivia/games/memory/sequence_recall_screen.dart';
import 'package:cognivia/games/multitasking/dual_task_screen.dart';
import 'package:cognivia/games/patterns/pattern_matrix_screen.dart';
import 'package:cognivia/games/problem_solving/water_sort_screen.dart';
import 'package:cognivia/games/spatial/mental_rotation_screen.dart';
import 'package:cognivia/games/speed/reaction_tap_screen.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:cognivia/core/storage/progress_database_native.dart'
    if (dart.library.js_interop) 'package:cognivia/core/storage/progress_database_web.dart';

void main() {
  if (!kDebugMode) throw StateError('Debug builds only.');
  WidgetsFlutterBinding.ensureInitialized();
  final store = MemorySqlStore.open(openProgressDatabase);
  final query = Uri.base.queryParameters;
  final game = GameDefinition.byId[query['game'] ?? 'LOG04']!;
  final dark = query['dark'] == '1';
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: Locale(query['vi'] == '1' ? 'vi' : 'en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: cogniviaTheme(Brightness.light),
      darkTheme: cogniviaTheme(Brightness.dark),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: GameSkillScope(
        skill: game.primary,
        game: game,
        child: SkillTheme(skill: game.primary, child: _screen(game, store)),
      ),
    ),
  );
}

Widget _screen(GameDefinition game, MemorySqlStore store) => switch (game) {
  GameDefinition.memory => MemoryGridScreen(
    sessionStore: store,
    initialSeed: 7,
  ),
  GameDefinition.logic => LogicGridScreen(initialSeed: 7, store: store),
  GameDefinition.color => ColorConflictScreen(initialSeed: 7, store: store),
  GameDefinition.addition => QuickAdditionScreen(initialSeed: 7, store: store),
  GameDefinition.rotation => MentalRotationScreen(initialSeed: 7, store: store),
  GameDefinition.reaction => ReactionTapScreen(initialSeed: 7, store: store),
  GameDefinition.words => WordBuilderScreen(initialSeed: 7, store: store),
  GameDefinition.water => WaterSortScreen(initialSeed: 7, store: store),
  GameDefinition.matrix => PatternMatrixScreen(initialSeed: 7, store: store),
  GameDefinition.sequence => SequenceRecallScreen(initialSeed: 7, store: store),
  GameDefinition.cardMatch => CardMatchScreen(initialSeed: 7, store: store),
  GameDefinition.sudoku => MiniSudokuScreen(initialSeed: 7, store: store),
  GameDefinition.dual => DualTaskScreen(
    initialSeed: 7,
    initialTimed: false,
    store: store,
  ),
  _ => premiumGameScreen(game, seed: 7, store: store, levelStore: store),
};
