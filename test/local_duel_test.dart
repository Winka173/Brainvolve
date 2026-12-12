import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/challenge/daily_challenge.dart';
import 'package:cognivia/features/modes/local_duel_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/synonym_match_rules.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('seeded results since a time come back oldest first', () async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    Future<void> play(int seed, int misses) async {
      var session = await store.startSynonymMatch(
        seed: seed,
        tier: SynonymMatchTier.starter,
      );
      Future<void> send(String action) async {
        session = await store.saveSynonymMatch(session, action, activeMs: 10);
      }

      await send(ContentLanguage.english.action);
      for (var round = 0; round < SynonymMatchTier.starter.rounds; round++) {
        if (round > 0) await send(LanguageChoiceRun.advanceAction);
        final q = session.replay().puzzle;
        await send(
          LanguageChoiceRun.answerAction(
            round < misses
                ? (q.answerIndex + 1) % q.optionCount
                : q.answerIndex,
          ),
        );
      }
    }

    await play(5, 0);
    final since = DateTime.now();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await play(5, 2);
    await play(6, 0);
    await play(5, 1);
    final results = await store.seededResultsSince(
      GameDefinition.synonymMatch,
      5,
      since,
    );
    expect([for (final r in results) r.score], [75, 88]);
  });

  test('duel games are free, seedable and compatible', () {
    final games = LocalDuelSetupScreen.games;
    expect(games, hasLength(24));
    expect(games, isNot(contains(GameDefinition.memory)));
    expect(games.every((g) => g.access == GameAccess.free), isTrue);
  });

  testWidgets('players take turns and the higher percentage wins', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const locale = Locale('vi');
    final copy = lookupAppLocalizations(locale);
    final store = _Store();
    final seeds = <int?>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(),
        home: LocalDuelScreen(
          store: store,
          game: GameDefinition.addition,
          seed: 77,
          startedAt: DateTime(2026, 12, 11),
          openGame: (game, {seed}) {
            seeds.add(seed);
            return const Scaffold(body: Text('game'));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> turn(int player, int score) async {
      final play = find.text(copy.duelPlay(player));
      await tester.scrollUntilVisible(play, 200);
      await tester.ensureVisible(play);
      await tester.pumpAndSettle();
      await tester.tap(play);
      await tester.pumpAndSettle();
      store.results.add(_entry(score));
      Navigator.of(tester.element(find.text('game'))).pop();
      await tester.pumpAndSettle();
    }

    expect(find.text(copy.duelTurn(1)), findsOneWidget);
    await turn(1, 70);
    expect(
      find.text(copy.duelScore(1, 70, 100), skipOffstage: false),
      findsOneWidget,
    );
    expect(find.text(copy.duelTurn(2), skipOffstage: false), findsOneWidget);
    await turn(2, 85);
    expect(find.text(copy.duelWinner(2), skipOffstage: false), findsOneWidget);
    expect(find.text(copy.duelPlay(3)), findsNothing);
    expect(seeds, [77, 77]);
    expect(tester.takeException(), isNull);
  });
}

HistoryEntry _entry(int score) => HistoryEntry(
  game: GameDefinition.addition,
  id: '$score',
  completedAt: DateTime(2026, 12, 11, 1),
  score: score,
  maximum: 100,
  tier: 'starter',
  timing: HistoryTiming.selfPaced,
  variant: HistoryVariant.regular,
  scoreVersion: 1,
);

class _Store implements DailyChallengeStore {
  final runs = <GameMode, Map<String, Object?>>{};

  @override
  Future<Map<String, Object?>?> loadModeRun(GameMode mode) async => runs[mode];

  @override
  Future<void> saveModeRun(GameMode mode, Map<String, Object?> state) async =>
      runs[mode] = state;

  @override
  Future<void> clearModeRun(GameMode mode) async => runs.remove(mode);

  @override
  Future<int?> unfinishedSeed(GameDefinition game) async => null;

  @override
  Future<void> discardUnfinished(GameDefinition game) async {}

  final results = <HistoryEntry>[];

  @override
  Future<HistoryEntry?> bestChallengeResult(
    GameDefinition game,
    int seed,
  ) async => null;

  @override
  Future<List<HistoryEntry>> seededResultsSince(
    GameDefinition game,
    int seed,
    DateTime since,
  ) async => List.of(results);
}
