import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/training/daily_training.dart';
import 'package:cognivia/features/training/daily_training_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/word_builder_screen.dart';
import 'package:cognivia/games/memory/memory_grid_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/stage_game.dart' show stageScreen;

void main() {
  final copy = lookupAppLocalizations(const Locale('en'));

  /// Opens Daily Training, pushed from a first page, on a day whose plan
  /// starts with [game].
  Future<void> openDaily(
    WidgetTester tester,
    GameDefinition game, {
    Locale locale = const Locale('en'),
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.view
      ..physicalSize = const Size(390, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final day = List.generate(9, (i) => DateTime(2026, 12, 2 + i)).firstWhere(
      (date) =>
          DailyTrainingPlan.scheduledGames(
            DailyTrainingPlan.calendarDay(date),
          ).first ==
          game,
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => DailyTrainingScreen(
                  store: store,
                  openGame: (game) => switch (game) {
                    GameDefinition.memory => MemoryGridScreen(
                      sessionStore: store,
                    ),
                    GameDefinition.words => WordBuilderScreen(
                      initialSeed: 3,
                      store: store,
                    ),
                    _ => stageScreen(game, seed: 3, store: store),
                  },
                  openAssessment: (_) {},
                  now: () => day,
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  for (final game in DailyTrainingPlan.availableGames) {
    testWidgets('Play on ${game.name} answers at once and starts the game', (
      tester,
    ) async {
      await openDaily(tester, game);
      await tester.tap(find.text(copy.dailyPlay).first);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(DailyTrainingScreen), findsNothing);
      expect(find.text(copy.paused), findsNothing);
      expect(find.text(copy.start), findsNothing);
      expect(tester.takeException(), isNull);

      // Coming back later waits for the player on the pause page.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      for (final button in [copy.quit, copy.dailyTitle]) {
        if (find.text(button).evaluate().isNotEmpty) {
          await tester.tap(find.text(button).last);
          await tester.pumpAndSettle();
          break;
        }
      }
      expect(find.byType(DailyTrainingScreen), findsOneWidget);
      await tester.tap(find.text(copy.resume));
      await tester.pump();
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(copy.paused), findsOneWidget);
    });
  }

  testWidgets('a pushed Daily Training page has a way back', (tester) async {
    await openDaily(tester, GameDefinition.dual);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });
}
