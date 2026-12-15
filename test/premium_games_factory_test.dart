import 'package:cognivia/app/premium_games.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('every premium game opens from the app factory', (tester) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final premium = [
      for (final game in GameDefinition.values)
        if (game.access == GameAccess.premium) game,
    ];
    expect(premium, hasLength(GameDefinition.values.length - 25));
    for (final game in premium) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(game),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: premiumGameScreen(game, seed: 7, store: store),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: game.id);
      expect(find.byType(Scaffold), findsWidgets, reason: game.id);
    }
  });
}
