import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/challenge/daily_challenge.dart';
import 'package:cognivia/features/modes/campaign.dart';
import 'package:cognivia/features/modes/endless_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryEntry entry(GameDefinition game, int score, {String id = ''}) =>
    HistoryEntry(
      game: game,
      id: '${game.id}-$score-$id',
      completedAt: DateTime(2026, 12, 11),
      score: score,
      maximum: 100,
      tier: 'starter',
      timing: HistoryTiming.selfPaced,
      variant: HistoryVariant.regular,
      scoreVersion: 1,
    );

void main() {
  test('Endless offers only games with unbounded generation', () {
    final games = EndlessSetupScreen.games;
    expect(games, isNot(contains(GameDefinition.words)));
    expect(games, isNot(contains(GameDefinition.anagram)));
    expect(games, contains(GameDefinition.memory));
    // The 25 free games minus those without endless generation.
    expect(games, hasLength(24));
    expect(games.every((g) => !g.authoredContent), isTrue);
  });

  testWidgets('Endless counts consecutive finished decks', (tester) async {
    final copy = lookupAppLocalizations(const Locale('en'));
    final store = _Seeded();
    final seeds = <int?>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: EndlessScreen(
          store: store,
          game: GameDefinition.addition,
          baseSeed: 500,
          startedAt: DateTime(2026, 12, 11),
          openGame: (game, {seed}) {
            seeds.add(seed);
            return const Scaffold(body: Text('game'));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(copy.endlessStart), findsOneWidget);
    for (final score in [80, 100, 60]) {
      await tester.tap(find.text(copy.endlessPlay(seeds.length + 1)));
      await tester.pumpAndSettle();
      store.done[seeds.last!] = entry(GameDefinition.addition, score);
      Navigator.of(tester.element(find.text('game'))).pop();
      await tester.pumpAndSettle();
    }
    expect(seeds, [500, 501, 502]);
    expect(find.text(copy.endlessProgress(3, 80)), findsOneWidget);
    expect(find.text(copy.endlessPlay(4)), findsOneWidget);
  });

  test('Campaign chapters unlock in order at the clear threshold', () async {
    final layout = Campaign.layout;
    expect([for (final (skill, _) in layout) skill], SkillAxis.values);
    final first = layout[0].$2, second = layout[1].$2;
    final store = _History([
      for (final g in first) entry(g, 70),
      entry(second.first, 69),
    ]);
    var campaign = await Campaign.load(store);
    expect(campaign.chapters[0].cleared, isTrue);
    expect(campaign.chapters[1].unlocked, isTrue);
    expect(campaign.chapters[1].cleared, isFalse);
    expect(campaign.chapters[2].unlocked, isFalse);
    store.entries.addAll([for (final g in second) entry(g, 95, id: 'b')]);
    campaign = await Campaign.load(store);
    expect(campaign.chapters[1].cleared, isTrue);
    expect(campaign.chapters[2].unlocked, isTrue);
    expect(campaign.chapters[3].unlocked, isFalse);
  });
}

class _Seeded implements DailyChallengeStore {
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

  final done = <int, HistoryEntry>{};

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
  ) async => [?done[seed]];
}

class _History implements GameHistoryStore {
  _History(this.entries);

  final List<HistoryEntry> entries;

  @override
  Future<HistoryPage> completedHistory({
    GameDefinition? game,
    HistoryCursor? after,
    int limit = 20,
  }) async => (
    entries: List<HistoryEntry>.unmodifiable(
      entries.where((e) => game == null || e.game == game),
    ),
    next: null,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
