import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/challenge/daily_challenge.dart';
import 'package:cognivia/features/modes/seeded_launch.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/synonym_match_rules.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the store reports and discards only the unfinished session', () async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    expect(await store.unfinishedSeed(GameDefinition.synonymMatch), isNull);
    var done = await store.startSynonymMatch(
      seed: 5,
      tier: SynonymMatchTier.starter,
    );
    Future<void> send(String action) async {
      done = await store.saveSynonymMatch(done, action, activeMs: 10);
    }

    await send(ContentLanguage.english.action);
    for (var round = 0; round < SynonymMatchTier.starter.rounds; round++) {
      if (round > 0) await send(LanguageChoiceRun.advanceAction);
      await send(
        LanguageChoiceRun.answerAction(done.replay().puzzle.answerIndex),
      );
    }
    await store.startSynonymMatch(seed: 9, tier: SynonymMatchTier.starter);
    expect(await store.unfinishedSeed(GameDefinition.synonymMatch), 9);
    expect(await store.unfinishedSeed(GameDefinition.antonymMatch), isNull);
    await store.discardUnfinished(GameDefinition.synonymMatch);
    expect(await store.unfinishedSeed(GameDefinition.synonymMatch), isNull);
    expect(await store.activeSynonymMatch(), isNull);
    expect(
      (await store.bestChallengeResult(GameDefinition.synonymMatch, 5))?.score,
      100,
    );
  });

  test('Memory Grid sessions are found by seed too', () async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    var session = await store.start(
      seed: 77,
      tier: MemoryTier.starter,
      selfPaced: true,
    );
    expect(await store.unfinishedSeed(GameDefinition.memory), 77);
    while (!session.isComplete) {
      session = await store.saveAnswer(session, session.toRun().board.targets);
    }
    expect(await store.unfinishedSeed(GameDefinition.memory), isNull);
    final best = await store.bestChallengeResult(GameDefinition.memory, 77);
    expect(best?.score, best?.maximum);
    expect(
      await store.seededResultsSince(
        GameDefinition.memory,
        77,
        DateTime.fromMillisecondsSinceEpoch(0),
      ),
      hasLength(1),
    );
    expect(await store.bestChallengeResult(GameDefinition.memory, 78), isNull);
    await store.start(seed: 80, tier: MemoryTier.starter, selfPaced: true);
    await store.discardUnfinished(GameDefinition.memory);
    expect(await store.unfinishedSeed(GameDefinition.memory), isNull);
  });

  for (final (label, discards) in [('discard', true), ('resume', false)]) {
    testWidgets(
      'an unfinished session with another puzzle asks first: $label',
      (tester) async {
        final copy = lookupAppLocalizations(const Locale('en'));
        final store = _Store(unfinished: 3);
        int? opened;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => openSeededGame(
                  context,
                  store: store,
                  game: GameDefinition.addition,
                  seed: 7,
                  openGame: (game, {seed}) {
                    opened = seed;
                    return const Scaffold(body: Text('game'));
                  },
                ),
                child: const Text('go'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('go'));
        await tester.pumpAndSettle();
        expect(find.text(copy.seededUnfinishedBody), findsOneWidget);
        await tester.tap(
          find.text(discards ? copy.seededDiscard : copy.seededResume),
        );
        await tester.pumpAndSettle();
        expect(store.discarded, discards);
        expect(opened, 7);
        expect(find.text('game'), findsOneWidget);
      },
    );
  }

  testWidgets('the same puzzle or no unfinished session opens directly', (
    tester,
  ) async {
    for (final unfinished in [null, 7]) {
      final store = _Store(unfinished: unfinished);
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(unfinished),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => openSeededGame(
                context,
                store: store,
                game: GameDefinition.addition,
                seed: 7,
                openGame: (game, {seed}) {
                  opened = true;
                  return const Scaffold(body: Text('game'));
                },
              ),
              child: const Text('go'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(opened, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
    }
  });
}

class _Store implements DailyChallengeStore {
  final runs = <GameMode, Map<String, Object?>>{};

  @override
  Future<Map<String, Object?>?> loadModeRun(GameMode mode) async => runs[mode];

  @override
  Future<void> saveModeRun(GameMode mode, Map<String, Object?> state) async =>
      runs[mode] = state;

  @override
  Future<void> clearModeRun(GameMode mode) async => runs.remove(mode);

  _Store({required this.unfinished});

  final int? unfinished;
  var discarded = false;

  @override
  Future<int?> unfinishedSeed(GameDefinition game) async => unfinished;

  @override
  Future<void> discardUnfinished(GameDefinition game) async => discarded = true;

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
  ) async => const [];
}
