import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/core/design/skill_palette.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/language/word_builder_screen.dart';
import 'package:cognivia/games/logic/odd_one_out_rules.dart';
import 'package:cognivia/games/logic/odd_one_out_screen.dart';
import 'package:cognivia/games/memory/memory_grid_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The three games on the shared play frame, through their real screens.
void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());

  Future<void> open(
    WidgetTester tester,
    GameDefinition game, {
    Locale locale = const Locale('en'),
    Size size = const Size(390, 844),
    double text = 1,
    Brightness brightness = Brightness.light,
    bool highContrast = false,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: cogniviaTheme(brightness, highContrast: highContrast),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(text),
            highContrast: highContrast,
          ),
          child: child!,
        ),
        home: GameSkillScope(
          skill: game.primary,
          game: game,
          child: switch (game) {
            GameDefinition.oddOneOut => OddOneOutScreen(
              initialSeed: 11,
              store: store,
            ),
            GameDefinition.memory => MemoryGridScreen(
              sessionStore: store,
              initialSeed: 7,
            ),
            _ => WordBuilderScreen(initialSeed: 19, store: store),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  const games = [
    GameDefinition.oddOneOut,
    GameDefinition.memory,
    GameDefinition.words,
  ];

  Finder tile(int i) => find.bySemanticsLabel(RegExp('^Tile ${i + 1},'));

  testWidgets('Odd One Out plays through and keeps its score', (tester) async {
    await open(tester, GameDefinition.oddOneOut);
    await press(tester, find.text('Start session'));
    final deck = OddOneOutDeck(seed: 11, tier: OddOneOutTier.starter);
    for (final (round, puzzle) in deck.puzzles.indexed) {
      expect(find.bySemanticsLabel('Round ${round + 1} of 6'), findsOneWidget);
      final wrong = round == 1;
      await press(
        tester,
        tile(wrong ? (puzzle.answerIndex + 1) % 4 : puzzle.answerIndex),
      );
      if (wrong) {
        // The reason takes the place of the question, and waits.
        expect(find.text('Find the outlier'), findsNothing);
        expect(find.text('Next round'), findsOneWidget);
        await press(tester, find.text('Next round'));
      }
    }
    expect(find.text('5/6'), findsOneWidget);
    expect(find.text('5 of 6 answers correct'), findsOneWidget);
    expect(find.text('In-app score: 83/100'), findsOneWidget);
    final saved = (await store.latestOddOneOut())!.replay();
    expect(saved.marks, [true, false, true, true, true, true]);
    expect(saved.points, 83);
  });

  testWidgets('a reopened session still shows its finished rounds', (
    tester,
  ) async {
    await open(tester, GameDefinition.oddOneOut);
    await press(tester, find.text('Start session'));
    final deck = OddOneOutDeck(seed: 11, tier: OddOneOutTier.starter);
    await press(tester, tile(deck.puzzles[0].answerIndex));
    await open(tester, GameDefinition.oddOneOut);
    expect(find.text('Session paused'), findsOneWidget);
    // The rules live here now, and the way out.
    expect(find.text('How to play'), findsOneWidget);
    expect(find.text('Leave'), findsOneWidget);
    await press(tester, find.text('Resume'));
    expect(find.bySemanticsLabel('Round 2 of 6'), findsOneWidget);
    expect(tester.widget<PlayShelf>(find.byType(PlayShelf)).marks, [true]);
  });

  testWidgets('a letter in the word can be tapped back out', (tester) async {
    await open(tester, GameDefinition.words);
    await press(tester, find.text('Start session'));
    final letter = find.byKey(const ValueKey('word-tile-0'));
    final home = tester.getRect(letter);
    await press(tester, letter);
    expect(tester.getRect(letter), isNot(home));
    expect(find.bySemanticsLabel(RegExp('^Remove tile 1')), findsOneWidget);
    await press(tester, letter);
    expect(tester.getRect(letter), home);
  });

  for (final game in games) {
    testWidgets('${game.name} fits 320 px in every language', (tester) async {
      for (final locale in AppLocalizations.supportedLocales) {
        final copy = lookupAppLocalizations(locale);
        await open(
          tester,
          game,
          locale: locale,
          size: const Size(320, 640),
          brightness: Brightness.dark,
        );
        await press(tester, find.text(copy.tutorial));
        expect(find.byType(PlayPiece), findsWidgets, reason: '$locale');
        expect(tester.takeException(), isNull, reason: '$locale');
      }
    });

    testWidgets('${game.name} holds up large, high contrast and sideways', (
      tester,
    ) async {
      final copy = lookupAppLocalizations(const Locale('de'));
      for (final (size, text, high) in const [
        (Size(320, 640), 2.0, false),
        (Size(320, 640), 2.0, true),
        (Size(740, 340), 1.0, false),
        (Size(740, 340), 2.0, false),
        (Size(1180, 820), 1.0, true),
      ]) {
        await open(
          tester,
          game,
          locale: const Locale('de'),
          size: size,
          text: text,
          highContrast: high,
        );
        await press(tester, find.text(copy.tutorial));
        expect(find.byType(PlayPiece), findsWidgets);
        await press(tester, find.byTooltip(copy.pause));
        expect(find.text(copy.paused), findsOneWidget);
        await press(tester, find.text(copy.resume));
        expect(find.byType(PlayPiece), findsWidgets);
        expect(tester.takeException(), isNull, reason: '$size x$text');
      }
    });

    testWidgets('${game.name} meets the tap target and label guidelines', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester, game);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await press(tester, find.text('Try a practice round'));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });
  }
}
