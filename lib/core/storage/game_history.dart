import '../../games/framework/game_definition.dart';

enum HistoryTiming { selfPaced, timed }

enum HistoryVariant {
  regular,
  shapeCues,
  englishWords,
  vietnameseWords,

  /// Word content in another language; [HistoryEntry.language] says which.
  otherWords,
  soundCues,
  visualPitchCues,
  continuousTracking,
  stepTracking,
  extendedTime,
}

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
    this.language,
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

  /// Content language code for [HistoryVariant.otherWords].
  final String? language;
}

typedef HistoryPage = ({List<HistoryEntry> entries, HistoryCursor? next});

typedef HistoryExportCursor = ({
  HistoryCursor position,
  int revision,
  GameDefinition? game,
});
typedef HistoryExportPart = ({
  List<HistoryEntry> entries,
  HistoryExportCursor? next,
});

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

final class HistoryExportChanged implements Exception {
  const HistoryExportChanged();
}

abstract interface class GameHistoryStore {
  Future<HistoryPage> completedHistory({
    GameDefinition? game,
    HistoryCursor? after,
    int limit = 20,
  });

  Future<List<HistoryEntry>> historyForExport({GameDefinition? game});

  Future<HistoryExportPart> historyExportPart({
    GameDefinition? game,
    HistoryExportCursor? after,
  });

  /// Summarizes saved completions and measured play time by local completion date.
  Future<List<HistoryActivityDay>> historyActivity(
    HistoryWindow window, {
    required DateTime asOf,
  });
}
