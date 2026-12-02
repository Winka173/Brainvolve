import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/insights/personal_records.dart';
import 'package:cognivia/features/insights/personal_score_trends_screen.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'score trends use only comparable rows and keep chronological scores',
    () async {
      HistoryEntry result(
        String id,
        int day,
        int score, {
        String tier = 'starter',
        int version = 1,
        int maximum = 100,
        HistoryVariant variant = HistoryVariant.englishWords,
      }) => HistoryEntry(
        game: GameDefinition.words,
        id: id,
        completedAt: DateTime.utc(2026, 12, day),
        score: score,
        maximum: maximum,
        tier: tier,
        timing: HistoryTiming.selfPaced,
        variant: variant,
        scoreVersion: version,
      );
      final store = _Pages([
        result('current', 10, 80),
        result('new-rules', 9, 80, version: 2),
        result('different-maximum', 8, 60, maximum: 120),
        result(
          'different-language',
          7,
          80,
          variant: HistoryVariant.vietnameseWords,
        ),
        result('older-matching', 6, 60),
        result('other-tier', 5, 100, tier: 'standard'),
      ], []);
      final trends = await personalScoreTrends(store, GameDefinition.words);
      expect(trends.single.map((entry) => entry.id), [
        'older-matching',
        'current',
      ]);
    },
  );

  test(
    'records compare only matching tier, timing, language and score version through multiple pages',
    () async {
      const game = GameDefinition.words;
      HistoryEntry entry(
        String id,
        int score, {
        HistoryVariant variant = HistoryVariant.englishWords,
        HistoryTiming timing = HistoryTiming.selfPaced,
        String tier = 'starter',
        int version = 1,
      }) => HistoryEntry(
        game: game,
        id: id,
        completedAt: DateTime.utc(2026, 12, 2),
        score: score,
        maximum: 100,
        tier: tier,
        timing: timing,
        variant: variant,
        scoreVersion: version,
      );

      final store = _Pages(
        [
          entry('newer-weaker', 75),
          entry('english2', 55, version: 2),
          entry('timed', 45, timing: HistoryTiming.timed),
        ],
        [
          entry('earlier-better', 90),
          entry('older-tie', 90),
          entry('vietnamese', 59, variant: HistoryVariant.vietnameseWords),
          entry('advanced', 85, tier: 'advanced'),
        ],
      );
      final best = await personalRecords(store, game);
      expect(
        best.map((record) => record.id),
        unorderedEquals([
          'earlier-better',
          'english2',
          'timed',
          'vietnamese',
          'advanced',
        ]),
      );
    },
  );

  testWidgets('Vietnamese trends show raw points at 200 percent text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 740);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    HistoryEntry sample(int score, int day) => HistoryEntry(
      game: GameDefinition.words,
      id: '$day',
      completedAt: DateTime.utc(2026, 12, day),
      score: score,
      maximum: 100,
      tier: 'starter',
      timing: HistoryTiming.selfPaced,
      variant: HistoryVariant.vietnameseWords,
      scoreVersion: 1,
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PersonalScoreTrendsScreen(
          store: _Pages([sample(78, 2), sample(40, 1)], []),
          game: GameDefinition.words,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final copy = AppLocalizations.of(
      tester.element(find.byType(PersonalScoreTrendsScreen)),
    );
    expect(find.text(copy.historyScoreTrends), findsOneWidget);
    final first = find.text(copy.scoreCount(40, 100));
    final latest = find.text(copy.scoreCount(78, 100));
    await tester.scrollUntilVisible(latest, 120);
    expect(tester.getTopLeft(first).dy, lessThan(tester.getTopLeft(latest).dy));
    expect(tester.takeException(), isNull);
  });
}

class _Pages implements GameHistoryStore {
  const _Pages(this.first, this.second);
  final List<HistoryEntry> first;
  final List<HistoryEntry> second;

  @override
  Future<List<HistoryEntry>> historyForExport({GameDefinition? game}) =>
      throw UnimplementedError();

  @override
  Future<HistoryExportPart> historyExportPart({
    GameDefinition? game,
    HistoryExportCursor? after,
  }) => throw UnimplementedError();

  @override
  Future<List<HistoryActivityDay>> historyActivity(
    HistoryWindow window, {
    required DateTime asOf,
  }) => throw UnimplementedError();

  @override
  Future<HistoryPage> completedHistory({
    GameDefinition? game,
    HistoryCursor? after,
    int limit = 20,
  }) async {
    expect(game, GameDefinition.words);
    return after == null
        ? (entries: first, next: (completedMs: 123, source: 1, sequence: 4))
        : (entries: second, next: null);
  }
}
