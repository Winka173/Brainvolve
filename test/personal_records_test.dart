import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/insights/personal_records.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
}

class _Pages implements GameHistoryStore {
  const _Pages(this.first, this.second);
  final List<HistoryEntry> first;
  final List<HistoryEntry> second;

  @override
  Future<List<HistoryEntry>> historyForExport({GameDefinition? game}) =>
      throw UnimplementedError();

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
