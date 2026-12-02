import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_database_native.dart'
    if (dart.library.js_interop) 'package:cognivia/core/storage/progress_database_web.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

void runPremiumGamePreview({
  required String configuredGame,
  required Widget Function(MemorySqlStore store, String game) buildGame,
}) {
  if (!kDebugMode) {
    throw StateError('The premium game preview requires a debug build.');
  }
  WidgetsFlutterBinding.ensureInitialized();
  final store = MemorySqlStore.open(openProgressDatabase);
  final game = Uri.base.queryParameters['game'] ?? configuredGame;
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: cogniviaTheme(Brightness.light),
      darkTheme: cogniviaTheme(Brightness.dark),
      home: buildGame(store, game),
    ),
  );
}
