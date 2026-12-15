import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/insights/year_recap.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryEntry _e(GameDefinition game, DateTime at, int score) => HistoryEntry(
  game: game,
  id: '${at.millisecondsSinceEpoch}${game.id}',
  completedAt: at,
  score: score,
  maximum: 100,
  tier: 'starter',
  timing: HistoryTiming.values.first,
  variant: HistoryVariant.values.first,
  scoreVersion: 1,
);

void main() {
  test('recap counts days, the longest run, top skill and perfect scores', () {
    final history = [
      _e(GameDefinition.wordGrid, DateTime(2026, 3, 1, 9), 100),
      _e(GameDefinition.wordGuess, DateTime(2026, 3, 2, 9), 50),
      _e(GameDefinition.wordGuess, DateTime(2026, 3, 3, 9), 70),
      _e(GameDefinition.nonogram, DateTime(2026, 3, 3, 20), 100),
      _e(GameDefinition.nonogram, DateTime(2026, 5, 9), 40),
      _e(GameDefinition.nonogram, DateTime(2025, 12, 31), 100),
    ];
    final r = yearRecap(history, 2026);
    expect(r.sessions, 5);
    expect(r.days, 4);
    expect(r.longestRun, 3);
    expect(r.perfect, 2);
    expect(r.topSkill, SkillAxis.language);
    expect(yearRecap(history, 2024).sessions, 0);
  });
}
