import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/language/word_builder_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());
  Future<void> open(
    WidgetTester tester, [
    Locale locale = const Locale('en'),
    int Function()? elapsedMilliseconds,
  ]) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: WordBuilderScreen(
          initialSeed: 19,
          store: store,
          elapsedMilliseconds: elapsedMilliseconds,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> buildWord(
    WidgetTester tester,
    WordBoard board,
    String word,
  ) async {
    final used = <int>{};
    for (final letter in word.characters) {
      final index = board.tiles.indexed
          .firstWhere((tile) => tile.$2 == letter && used.add(tile.$1))
          .$1;
      await press(tester, find.byKey(ValueKey('word-tile-$index')));
    }
  }

  testWidgets(
    'too-short and repeated guesses do not count, practice feedback offers examples',
    (tester) async {
      await open(tester);
      await press(tester, find.text('Try a practice round'));
      final board = WordBoard.generate(
        seed: 19,
        tier: WordTier.starter,
        language: WordLanguage.english,
      );
      final word = board.solutions.first;
      await buildWord(tester, board, word.characters.first);
      await press(tester, find.text('Check word'));
      expect(find.text('Use at least 3 letters.'), findsOneWidget);
      await press(tester, find.text('Clear word'));
      await buildWord(tester, board, word);
      await press(tester, find.text('Check word'));
      expect(find.text('1 of 3 words found'), findsOneWidget);
      await buildWord(tester, board, word);
      await press(tester, find.text('Check word'));
      expect(find.text('You already found that word.'), findsOneWidget);
      await press(tester, find.text('Finish this tray'));
      expect(find.text('Other words from this tray'), findsOneWidget);
      await press(tester, find.text('Done with practice'));
      expect(find.text('Start session'), findsOneWidget);
    },
  );

  testWidgets('four trays award exactly 100 for twelve accepted words', (
    tester,
  ) async {
    var elapsed = 0;
    await open(tester, const Locale('en'), () => elapsed);
    await press(tester, find.text('Start session'));
    final run = WordRun(
      seed: 19,
      tier: WordTier.starter,
      language: WordLanguage.english,
    );
    while (!run.complete) {
      final board = run.round.board;
      for (final word in board.solutions.take(board.tier.goal)) {
        elapsed += 300;
        await buildWord(tester, board, word);
        await press(tester, find.text('Check word'));
        if (elapsed == 300) {
          elapsed += 600;
          await press(tester, find.byTooltip('Pause'));
          expect((await store.activeWords())!.draft, [word]);
          expect((await store.activeWords())!.activeMs, 900);
          elapsed += 10000;
          await tester.pumpWidget(const SizedBox.shrink());
          await open(tester, const Locale('en'), () => elapsed);
          await press(tester, find.text('Resume'));
          expect(find.text('1 of 3 words found'), findsOneWidget);
        }
      }
      run.advance();
      elapsed += 3000;
      await press(
        tester,
        find.text(run.complete ? 'See results' : 'Next round'),
      );
    }
    expect(find.text('100 / 100'), findsOneWidget);
    expect(find.text('12 of 12 words found'), findsOneWidget);
    expect((await store.latestWordsResult())!.activeMs, 4200);
  });

  testWidgets(
    'Vietnamese at 200% text accepts an accented word using positional tiles',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(345, 770));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, const Locale('vi'));
      final copy = lookupAppLocalizations(const Locale('vi'));
      await press(tester, find.text(copy.tutorial));
      final board = WordBoard.practice(WordLanguage.vietnamese);
      final word = board.solutions.firstWhere(
        (word) => word.runes.any((code) => code > 127),
      );
      await buildWord(tester, board, word);
      await press(tester, find.text(copy.wordSubmit));
      expect(find.text(copy.wordAccepted(word.toUpperCase())), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
