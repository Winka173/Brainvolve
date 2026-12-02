import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_database_native.dart'
    if (dart.library.js_interop) 'package:cognivia/core/storage/progress_database_web.dart';
import 'package:cognivia/games/memory/object_recall_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

void main() {
  if (!kDebugMode) {
    throw StateError('The Object Recall preview requires a debug build.');
  }
  WidgetsFlutterBinding.ensureInitialized();
  final store = MemorySqlStore.open(openProgressDatabase);
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: cogniviaTheme(Brightness.light),
      darkTheme: cogniviaTheme(Brightness.dark),
      home: ObjectRecallScreen(initialSeed: 61, store: store),
    ),
  );
}
