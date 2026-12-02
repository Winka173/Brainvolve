import '../../games/framework/game_definition.dart';

enum HistoryTiming { selfPaced, timed }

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
  });

  final GameDefinition game;
  final String id;
  final DateTime completedAt;
  final int score;
  final int maximum;
  final String tier;
  final HistoryTiming timing;
}

typedef HistoryPage = ({List<HistoryEntry> entries, HistoryCursor? next});

abstract interface class GameHistoryStore {
  Future<HistoryPage> completedHistory({
    GameDefinition? game,
    HistoryCursor? after,
    int limit = 20,
  });
}
