import 'package:cognivia/features/modes/daily_puzzles_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/framework/seeded_random.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/language/word_guess_rules.dart';
import 'package:cognivia/games/language/word_guess_screen.dart';
import 'package:cognivia/l10n/game_copy.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the weekly puzzle stays the same Monday to Sunday', () {
    final monday = DateTime(2026, 12, 14);
    final week = weeklyPuzzle(monday);
    for (var d = 1; d < 7; d++) {
      expect(weeklyPuzzle(monday.add(Duration(days: d))), week);
    }
    final next = weeklyPuzzle(monday.add(const Duration(days: 7)));
    expect(next.$1, isNot(week.$1));
    expect(week.$2, inInclusiveRange(1, SeededRandom.maxSeed));
    for (final game in weeklyPuzzleGames) {
      expect(game.access, GameAccess.free, reason: game.name);
    }
  });

  test('daily seeds are stable per day and game, and in range', () {
    final day = DateTime(2026, 12, 16);
    for (final game in dailyPuzzleGames) {
      final seed = dailySeed(day, game);
      expect(seed, dailySeed(DateTime(2026, 12, 16, 23, 59), game));
      expect(seed, inInclusiveRange(1, SeededRandom.maxSeed));
      expect(dailySeed(day.add(const Duration(days: 1)), game), isNot(seed));
    }
    expect(
      dailySeed(day, GameDefinition.wordGuess),
      isNot(dailySeed(day, GameDefinition.fourGroups)),
    );
  });

  test('the share text shows colours only', () {
    final copy = lookupAppLocalizations(const Locale('en'));
    final run = WordGuessRun(WordGuessDeck.practice(WordLanguage.english), 6);
    for (final word in ['dog', 'cat']) {
      for (final l in word.characters) {
        run.apply(l);
      }
      run.apply(WordGuessRun.submitAction);
    }
    final text = wordGuessShareText(copy, run);
    expect(text, startsWith('${copy.wordGuessTitle} 2/6'));
    expect(text.contains('cat'), isFalse);
    expect(text.split('\n'), hasLength(3));
  });

  testWidgets('daily screen counts down and opens today and earlier days', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 3000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final opened = <(GameDefinition, int)>[];
    final now = DateTime(2026, 12, 16, 21, 30);
    const locale = Locale('en');
    final copy = lookupAppLocalizations(locale);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DailyPuzzlesScreen(
          now: () => now,
          open: (context, game, seed) => opened.add((game, seed)),
          scores: (game) async =>
              game == GameDefinition.nonogram ? [80, 100] : [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(copy.dailyPuzzlesNext(2, 30)), findsOneWidget);
    expect(find.text(copy.dailyPuzzlesStats(2, 100, 90)), findsOneWidget);
    expect(find.text(dailyPuzzleGames.first.title(copy)), findsOneWidget);
    await tester.tap(find.text(copy.dailyPuzzlesPlayToday).first);
    expect(opened.single, (
      dailyPuzzleGames.first,
      dailySeed(DateTime(2026, 12, 16), dailyPuzzleGames.first),
    ));
    await tester.tap(find.byType(ActionChip).first);
    expect(
      opened.last.$2,
      dailySeed(DateTime(2026, 12, 15), dailyPuzzleGames.first),
    );
  });
}
