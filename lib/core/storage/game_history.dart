import '../../games/framework/game_definition.dart';

enum HistoryTiming { selfPaced, timed }

enum HistoryVariant { regular, shapeCues, englishWords, vietnameseWords }

typedef HistoryCursor = ({int completedMs, int source, int sequence});

final class HistoryEntry {
  const HistoryEntry({
    required this.game,
    required this.id,
    required this.completedAt,
    required this.score,
    required this.maximum,
    required this.tier,
    required this.timing,
    required this.variant,
    required this.scoreVersion,
    this.activeMs,
  });

  final GameDefinition game;
  final String id;
  final DateTime completedAt;
  final int score;
  final int maximum;
  final String tier;
  final HistoryTiming timing;
  final HistoryVariant variant;
  final int scoreVersion;
  final int? activeMs;
}

typedef HistoryPage = ({List<HistoryEntry> entries, HistoryCursor? next});

enum HistoryWindow {
  week(7),
  month(30),
  year(365);

  const HistoryWindow(this.days);
  final int days;
}

typedef HistoryActivityDay = ({
  DateTime date,
  int completions,
  int measuredSessions,
  int? activeMs,
});

final class HistoryExportTooLarge implements Exception {
  const HistoryExportTooLarge();
}

abstract interface class GameHistoryStore {
  Future<HistoryPage> completedHistory({
    GameDefinition? game,
    HistoryCursor? after,
    int limit = 20,
  });

  Future<List<HistoryEntry>> historyForExport({GameDefinition? game});

  /// Summarizes saved completions and measured play time by local completion date.
  Future<List<HistoryActivityDay>> historyActivity(
    HistoryWindow window, {
    required DateTime asOf,
  });
}
