import '../../core/storage/game_history.dart';
import '../../core/design/kids_mode.dart';
import '../../games/framework/game_definition.dart';

typedef ScoreGroup = ({
  String tier,
  HistoryTiming timing,
  HistoryVariant variant,
  String? language,
  int scoreVersion,
  int maximum,
});

ScoreGroup scoreGroup(HistoryEntry entry) => (
  tier: entry.tier,
  timing: entry.timing,
  variant: entry.variant,
  language: entry.language,
  scoreVersion: entry.scoreVersion,
  maximum: entry.maximum,
);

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
      if (isKidsSession(entry.game.id, entry.id)) continue;
      final group = scoreGroup(entry);
      final current = best[group];
      if (current == null || entry.score > current.score) best[group] = entry;
    }
    next = page.next;
  } while (next != null);
  return List.unmodifiable(best.values);
}

/// Reads a bounded slice in newest-first database order, then shows each
/// comparable group's measured scores from oldest to newest.
Future<List<List<HistoryEntry>>> personalScoreTrends(
  GameHistoryStore store,
  GameDefinition game,
) async {
  final page = await store.completedHistory(game: game, limit: 100);
  final groups = <ScoreGroup, List<HistoryEntry>>{};
  for (final entry in page.entries) {
    if (entry.game != game ||
        entry.maximum < 1 ||
        entry.score < 0 ||
        entry.score > entry.maximum) {
      throw const FormatException('Invalid game history.');
    }
    final comparable = groups.putIfAbsent(scoreGroup(entry), () => []);
    if (comparable.length < 6) comparable.add(entry);
  }
  return List.unmodifiable([
    for (final group in groups.values)
      if (group.length >= 2) List<HistoryEntry>.unmodifiable(group.reversed),
  ]);
}
