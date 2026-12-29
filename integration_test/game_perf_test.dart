// Frame times of three games played on a device in profile mode:
//
// flutter drive --profile --driver=test_driver/game_perf_driver.dart \
//   --target=integration_test/game_perf_test.dart -d <device>
//
// It uses only keys and labels that the screens had before the shared play
// frame too, so the same file measures an older commit for comparison.
import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/design/skill_palette.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/language/word_builder_screen.dart';
import 'package:cognivia/games/logic/odd_one_out_rules.dart';
import 'package:cognivia/games/logic/odd_one_out_screen.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/games/memory/memory_grid_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final copy = lookupAppLocalizations(const Locale('en'));

  for (final name in ['odd', 'grid', 'word']) {
    testWidgets(name, (tester) async {
      final store = MemorySqlStore(NativeDatabase.memory());
      final game = switch (name) {
        'odd' => GameDefinition.oddOneOut,
        'grid' => GameDefinition.memory,
        _ => GameDefinition.words,
      };
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: cogniviaTheme(Brightness.light),
          home: GameSkillScope(
            skill: game.primary,
            game: game,
            child: SkillTheme(
              skill: game.primary,
              child: switch (name) {
                'odd' => OddOneOutScreen(initialSeed: 11, store: store),
                'grid' => MemoryGridScreen(sessionStore: store, initialSeed: 7),
                _ => WordBuilderScreen(initialSeed: 19, store: store),
              },
            ),
          ),
        ),
      );
      Future<void> wait(int ms) => tester.pump(Duration(milliseconds: ms));
      Future<void> tap(Finder target, [int after = 150]) async {
        await tester.ensureVisible(target);
        await tester.tap(target, warnIfMissed: false);
        await wait(after);
      }

      Future<void> next() async {
        for (final text in {
          copy.next,
          copy.sequenceNextRound,
          copy.viewResults,
        }) {
          if (find.text(text).evaluate().isNotEmpty) {
            return tap(find.text(text), 700);
          }
        }
        await wait(700);
      }

      await wait(1500);
      await tap(find.text(copy.start), 100);
      await binding.watchPerformance(() async {
        await wait(1000);
        switch (name) {
          case 'odd':
            final deck = OddOneOutDeck(seed: 11, tier: OddOneOutTier.starter);
            for (final (round, puzzle) in deck.puzzles.indexed) {
              final pick = round == 1
                  ? (puzzle.answerIndex + 1) % puzzle.optionCount
                  : puzzle.answerIndex;
              final label = copy.oddTile(pick + 1, '#').split('#').first;
              await tap(
                find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}')).first,
                1300,
              );
              await next();
            }
          case 'grid':
            for (var round = 0; round < MemoryRun.roundCount; round++) {
              final board = MemoryBoard.generate(
                tier: MemoryTier.starter,
                seed: (7 - 1 + round * 104729) % MemoryBoard.maxSeed + 1,
              );
              await wait(3100);
              for (final cell in board.targets) {
                await tap(find.byKey(ValueKey('memory-cell-$cell')), 200);
              }
              await tap(find.text(copy.check), 1400);
              await next();
            }
          case _:
            final board = WordBoard.generate(
              seed: 19,
              tier: WordTier.starter,
              language: WordLanguage.english,
            );
            for (final word in board.solutions.take(board.tier.goal)) {
              final used = <int>{};
              for (final letter in word.characters) {
                final i = board.tiles.indexed
                    .firstWhere((t) => t.$2 == letter && used.add(t.$1))
                    .$1;
                await tap(find.byKey(ValueKey('word-tile-$i')), 200);
              }
              await tap(find.text(copy.wordSubmit), 1100);
            }
            await next();
        }
        await wait(1500);
      }, reportKey: name);
      await tester.pumpWidget(const SizedBox());
      await store.close();
    });
  }
}
