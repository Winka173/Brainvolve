import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/challenge/daily_challenge.dart';
import 'package:cognivia/features/challenge/daily_challenge_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/synonym_match_rules.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the pool is free, seedable and compatible', () {
    expect(DailyChallenge.pool.toSet(), hasLength(DailyChallenge.pool.length));
    for (final game in DailyChallenge.pool) {
      expect(game.access, GameAccess.free);
      expect(game, isNot(GameDefinition.memory));
      expect(game.compatibleWith(GameMode.dailyChallenge), isTrue);
    }
    // Every free game except Memory Grid, which opens without a seed.
    expect(DailyChallenge.pool, hasLength(25 - 1));
  });

  test('each cycle shows every pool game once and seeds stay valid', () {
    final n = DailyChallenge.pool.length;
    for (var cycle = 700; cycle < 1300; cycle++) {
      final games = {
        for (var d = cycle * n; d < (cycle + 1) * n; d++)
          DailyChallenge.gameFor(d),
      };
      expect(games, hasLength(n));
    }
    final seeds = <int>{};
    for (var day = 18000; day < 23000; day++) {
      final seed = DailyChallenge.seedFor(day);
      expect(seed, inInclusiveRange(1, 1000000000));
      seeds.add(seed);
    }
    expect(seeds.length, greaterThan(4990));
  });

  test('the local calendar day decides the challenge', () {
    final morning = DailyChallenge.forDate(DateTime(2026, 12, 11, 0, 5));
    final night = DailyChallenge.forDate(DateTime(2026, 12, 11, 23, 55));
    final next = DailyChallenge.forDate(DateTime(2026, 12, 12, 0, 5));
    expect(night.day, morning.day);
    expect(night.game, morning.game);
    expect(night.seed, morning.seed);
    expect(next.day, morning.day + 1);
    expect(next.seed, isNot(morning.seed));
  });

  test('weeks run Monday to Sunday on the local calendar', () {
    final monday = WeeklyChallenge.forDate(DateTime(2026, 12, 7, 0, 5));
    final sunday = WeeklyChallenge.forDate(DateTime(2026, 12, 13, 23, 55));
    final next = WeeklyChallenge.forDate(DateTime(2026, 12, 14, 0, 5));
    expect(DateTime(2026, 12, 7).weekday, DateTime.monday);
    expect(sunday.week, monday.week);
    expect(sunday.seed, monday.seed);
    expect(next.week, monday.week + 1);
    expect(monday.start, DateTime.utc(2026, 12, 7));
  });

  test('weekly games cycle the pool and differ from the first daily', () {
    final n = DailyChallenge.pool.length;
    for (var week = 2000; week < 4000; week++) {
      final game = WeeklyChallenge.gameFor(week);
      expect(DailyChallenge.pool, contains(game));
      expect(game, isNot(DailyChallenge.gameFor(week * 7 - 3)));
      expect(WeeklyChallenge.seedFor(week), inInclusiveRange(1, 1000000000));
    }
    final firstCycle = {
      for (var w = 100 * n; w < 101 * n; w++) WeeklyChallenge.gameFor(w),
    };
    // At most a few weeks swap to the next game to avoid the daily one.
    expect(firstCycle.length, greaterThanOrEqualTo(n - 3));
  });

  test('the store finds the best completed session with the seed', () async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    Future<void> play(int seed, {required bool perfect}) async {
      var session = await store.startSynonymMatch(
        seed: seed,
        tier: SynonymMatchTier.starter,
      );
      var ms = 0;
      Future<void> send(String action) async {
        ms += 50;
        session = await store.saveSynonymMatch(session, action, activeMs: ms);
      }

      await send(ContentLanguage.english.action);
      for (var round = 0; round < SynonymMatchTier.starter.rounds; round++) {
        if (round > 0) await send(LanguageChoiceRun.advanceAction);
        final q = session.replay().puzzle;
        final pick = perfect || round > 1
            ? q.answerIndex
            : (q.answerIndex + 1) % q.optionCount;
        await send(LanguageChoiceRun.answerAction(pick));
      }
      expect(session.replay().complete, isTrue);
    }

    await play(61, perfect: false);
    await play(62, perfect: true);
    await play(61, perfect: true);
    final best = await store.bestChallengeResult(
      GameDefinition.synonymMatch,
      61,
    );
    expect(best?.score, 100);
    expect(
      await store.bestChallengeResult(GameDefinition.synonymMatch, 63),
      isNull,
    );
    expect(
      await store.bestChallengeResult(GameDefinition.antonymMatch, 61),
      isNull,
    );
  });

  testWidgets('Vietnamese at 200% opens the game with the challenge seed', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final now = DateTime(2026, 12, 11, 9);
    final challenge = DailyChallenge.forDate(now);
    final store = _Store();
    int? opened;
    const locale = Locale('vi');
    final copy = lookupAppLocalizations(locale);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(),
        home: DailyChallengeScreen(
          store: store,
          now: () => now,
          openGame: (game, {seed}) {
            opened = seed;
            return const Scaffold(body: Text('game'));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(copy.challengeNotPlayed), findsOneWidget);
    expect(find.text(copy.challengeSeed(challenge.seed)), findsOneWidget);
    await tester.scrollUntilVisible(find.text(copy.challengePlay), 200);
    await tester.ensureVisible(find.text(copy.challengePlay));
    await tester.pumpAndSettle();
    await tester.tap(find.text(copy.challengePlay));
    await tester.pumpAndSettle();
    expect(opened, challenge.seed);
    store.best = HistoryEntry(
      game: challenge.game,
      id: 'x',
      completedAt: now,
      score: 80,
      maximum: 100,
      tier: 'starter',
      timing: HistoryTiming.selfPaced,
      variant: HistoryVariant.regular,
      scoreVersion: 1,
    );
    Navigator.of(tester.element(find.text('game'))).pop();
    await tester.pumpAndSettle();
    expect(find.text(copy.challengeBest(80, 100)), findsOneWidget);
    await tester.scrollUntilVisible(find.text(copy.challengeReplay), 200);
    expect(find.text(copy.challengeReplay), findsOneWidget);
    final weekly = WeeklyChallenge.forDate(now);
    final weekButton = find.text(copy.challengeWeekReplay);
    await tester.scrollUntilVisible(weekButton, 200);
    await tester.ensureVisible(weekButton);
    await tester.pumpAndSettle();
    await tester.tap(weekButton);
    await tester.pumpAndSettle();
    expect(opened, weekly.seed);
    expect(tester.takeException(), isNull);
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

  @override
  Future<int?> unfinishedSeed(GameDefinition game) async => null;

  @override
  Future<void> discardUnfinished(GameDefinition game) async {}

  HistoryEntry? best;

  @override
  Future<HistoryEntry?> bestChallengeResult(
    GameDefinition game,
    int seed,
  ) async => best;

  @override
  Future<List<HistoryEntry>> seededResultsSince(
    GameDefinition game,
    int seed,
    DateTime since,
  ) async => [?best];
}
