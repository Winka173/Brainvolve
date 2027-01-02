import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/choice_training_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/framework/puzzle_levels.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/play_games.dart' show gameScreen;
import 'support/stage_game.dart' show stageScreen;

/// Opening a game, starting any tier and opening a numbered level build
/// their boards on the main thread. Word games once read every language's
/// words there and held the screen for 13 seconds. The limit is several
/// times what this takes, so only a stall trips it.
const _limit = Duration(milliseconds: 2500);

void main() {
  testWidgets(
    'no game holds the screen while it opens or starts',
    (tester) async {
      final slow = <String>[];
      final watch = Stopwatch()..start();
      void lap(String what) {
        if (watch.elapsed > _limit) slow.add('$what ${watch.elapsed}');
        watch.reset();
      }

      for (final game in GameDefinition.values) {
        if (game == GameDefinition.memory || game == GameDefinition.words) {
          continue; // Opened by daily_play_test.dart.
        }
        final store = MemorySqlStore(NativeDatabase.memory());
        watch.reset();
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ['LOG02', 'SPA02', 'PAT02'].contains(game.id)
                ? gameScreen(game, store, seed: 3)
                : stageScreen(game, seed: 3, store: store),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        // The first game also loads the theme, the fonts and the database.
        if (game != GameDefinition.sequence) lap('${game.id} opens');

        final shared = find.byWidgetPredicate((w) => w is ChoiceTrainingScreen);
        if (shared.evaluate().isNotEmpty) {
          final dynamic screen = tester.widget(shared.first);
          for (var tier = 0; tier < 3; tier++) {
            for (final seed in const [7, 99991, 77777777]) {
              watch.reset();
              final dynamic session = await screen.actions.start(seed, tier);
              session.replay();
              lap('${game.id} tier $tier seed $seed');
              await screen.actions.discard(session);
            }
          }
          final measure =
              screen.levelDifficulty as double Function(int seed, int tier)?;
          for (final level in const [1, 600, 880, 950]) {
            watch.reset();
            rampedPuzzleSeed(level, 3, measure);
            lap('${game.id} level $level');
          }
        }
        await tester.pumpWidget(const SizedBox());
        await store.close();
      }
      expect(slow, isEmpty);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
