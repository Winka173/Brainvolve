import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';

typedef ScoreGroup = ({
  String tier,
  HistoryTiming timing,
  HistoryVariant variant,
  int scoreVersion,
});

Future<List<HistoryEntry>> personalRecords(
  GameHistoryStore store,
  GameDefinition game,
) async {
  final best = <ScoreGroup, HistoryEntry>{};
  HistoryCursor? next;
  do {
    final page = await store.completedHistory(
      game: game,
      after: next,
      limit: 100,
    );
    for (final entry in page.entries) {
      if (entry.game != game) {
        throw const FormatException('Unexpected game history.');
      }
      final group = (
        tier: entry.tier,
        timing: entry.timing,
        variant: entry.variant,
        scoreVersion: entry.scoreVersion,
      );
      final current = best[group];
      if (current == null || entry.score > current.score) best[group] = entry;
    }
    next = page.next;
  } while (next != null);
  return List.unmodifiable(best.values);
}
