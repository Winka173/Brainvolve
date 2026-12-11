import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../insights/personal_records.dart';

/// Campaign v1: one chapter per skill, in skill order, each made of that
/// skill's free games. A game is cleared by any saved result of at least
/// [clearPercent]%, and each chapter unlocks once the one before is cleared.
/// Progress is read from history, so it survives restarts and backups.
final class Campaign {
  const Campaign(this.chapters);

  static const version = 1;
  static const clearPercent = 70;

  final List<CampaignChapter> chapters;

  static List<(SkillAxis, List<GameDefinition>)> get layout => [
    for (final skill in SkillAxis.values)
      if (_games(skill) case final games when games.isNotEmpty) (skill, games),
  ];

  static List<GameDefinition> _games(SkillAxis skill) => [
    for (final game in GameDefinition.values)
      if (game.access == GameAccess.free &&
          game.primary == skill &&
          game.compatibleWith(GameMode.campaign))
        game,
  ];

  static bool clears(HistoryEntry entry) =>
      entry.score * 100 >= clearPercent * entry.maximum;

  static Future<Campaign> load(GameHistoryStore store) async {
    final chapters = <CampaignChapter>[];
    var unlocked = true;
    for (final (skill, games) in layout) {
      final best = <GameDefinition, HistoryEntry?>{};
      for (final game in games) {
        HistoryEntry? top;
        for (final r in await personalRecords(store, game)) {
          if (top == null || r.score * top.maximum > top.score * r.maximum) {
            top = r;
          }
        }
        best[game] = top;
      }
      final chapter = CampaignChapter(skill, best, unlocked: unlocked);
      chapters.add(chapter);
      unlocked = unlocked && chapter.cleared;
    }
    return Campaign(List.unmodifiable(chapters));
  }
}

final class CampaignChapter {
  CampaignChapter(
    this.skill,
    Map<GameDefinition, HistoryEntry?> best, {
    required this.unlocked,
  }) : best = Map.unmodifiable(best);

  final SkillAxis skill;
  final Map<GameDefinition, HistoryEntry?> best;
  final bool unlocked;

  int get clearedCount =>
      best.values.where((r) => r != null && Campaign.clears(r)).length;
  bool get cleared => clearedCount == best.length;
}
