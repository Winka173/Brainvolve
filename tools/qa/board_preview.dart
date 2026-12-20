// Debug-only preview of any premium-factory game inside the same skill
// scope as the app, for board visual checks: ?game=LOG04&dark=1&vi=1
import 'package:cognivia/app/premium_games.dart';
import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/design/skill_palette.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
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
        child: SkillTheme(
          skill: game.primary,
          child: premiumGameScreen(game, seed: 7, store: store),
        ),
      ),
    ),
  );
}
