import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/framework/result_insights.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryEntry _entry(DateTime at, int score, [int maximum = 100]) =>
    HistoryEntry(
      game: GameDefinition.water,
      id: '${at.microsecondsSinceEpoch}-$score',
      completedAt: at,
      score: score,
      maximum: maximum,
      tier: 'starter',
      timing: HistoryTiming.selfPaced,
      variant: HistoryVariant.regular,
      scoreVersion: 1,
    );

void main() {
  final now = DateTime.now();

  test('new best only when strictly above every earlier session', () {
    final old = [
      _entry(now.subtract(const Duration(days: 2)), 50),
      _entry(now.subtract(const Duration(days: 1)), 70),
    ];
    expect(ResultInsights.isNewBest(old, 80, 100, now), isTrue);
    expect(ResultInsights.isNewBest(old, 70, 100, now), isFalse);
    expect(ResultInsights.isNewBest(old, 60, 100, now), isFalse);
  });

  test('the current run does not count as its own rival', () {
    final entries = [
      _entry(now.subtract(const Duration(days: 1)), 70),
      _entry(now.subtract(const Duration(minutes: 2)), 80), // the run itself
    ];
    expect(ResultInsights.isNewBest(entries, 80, 100, now), isTrue);
    // An equally good old session blocks the badge.
    final tied = [
      _entry(now.subtract(const Duration(days: 3)), 80),
      _entry(now.subtract(const Duration(minutes: 2)), 80),
    ];
    expect(ResultInsights.isNewBest(tied, 80, 100, now), isFalse);
  });

  test('no badge on the very first session or with no maximum', () {
    expect(ResultInsights.isNewBest(const [], 80, 100, now), isFalse);
    final only = [_entry(now.subtract(const Duration(minutes: 2)), 80)];
    expect(ResultInsights.isNewBest(only, 80, 100, now), isFalse);
    expect(ResultInsights.isNewBest(const [], 80, 0, now), isFalse);
  });

  test('looksCurrent matches same numbers inside the window only', () {
    final e = _entry(now.subtract(const Duration(minutes: 5)), 80);
    expect(ResultInsights.looksCurrent(e, 80, 100, now), isTrue);
    expect(ResultInsights.looksCurrent(e, 81, 100, now), isFalse);
    final stale = _entry(now.subtract(const Duration(hours: 2)), 80);
    expect(ResultInsights.looksCurrent(stale, 80, 100, now), isFalse);
  });
}
