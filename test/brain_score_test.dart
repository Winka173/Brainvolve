import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/features/insights/brain_score.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryEntry _entry(
  GameDefinition game,
  DateTime at,
  int score, {
  String tier = 'starter',
}) => HistoryEntry(
  game: game,
  id: '${game.name}-${at.microsecondsSinceEpoch}',
  completedAt: at,
  score: score,
  maximum: 100,
  tier: tier,
  timing: HistoryTiming.selfPaced,
  variant: HistoryVariant.regular,
  scoreVersion: 1,
);

void main() {
  final now = DateTime(2026, 12, 20, 12);
  GameDefinition gameFor(SkillAxis skill) =>
      GameDefinition.values.firstWhere((g) => g.primary == skill);

  test('no history scores zero at Beginner', () {
    final score = brainScore(const [], now: now);
    expect(score.value, 0);
    expect(score.tier, BrainTier.beginner);
    expect(score.pointsToNext, 300);
  });

  test(
    'more skills and better results raise the score; tiers follow floors',
    () {
      final one = [_entry(gameFor(SkillAxis.values.first), now, 90)];
      final all = [
        for (final skill in SkillAxis.values) _entry(gameFor(skill), now, 90),
      ];
      final a = brainScore(one, now: now);
      final b = brainScore(all, now: now);
      expect(b.value, greaterThan(a.value));
      expect(b.value, lessThanOrEqualTo(1000));
      expect(brainTierOf(299), BrainTier.beginner);
      expect(brainTierOf(300), BrainTier.intermediate);
      expect(brainTierOf(800), BrainTier.expert);
      final harder = brainScore([
        for (final skill in SkillAxis.values)
          _entry(gameFor(skill), now, 90, tier: 'advanced'),
      ], now: now);
      expect(harder.value, greaterThan(b.value));
    },
  );

  test('weekly change compares with the score seven days ago', () {
    final skill = gameFor(SkillAxis.values.first);
    final history = [
      _entry(skill, now.subtract(const Duration(days: 10)), 40),
      _entry(skill, now, 95),
    ];
    final score = brainScore(history, now: now);
    expect(score.weeklyChange, greaterThan(0));
  });

  test('first week has no baseline: weekly change is zero', () {
    final skill = gameFor(SkillAxis.values.first);
    final score = brainScore([_entry(skill, now, 25)], now: now);
    expect(score.value, greaterThan(0));
    expect(score.weeklyChange, 0);
  });

  test('daily scores average each day and respect the window', () {
    final g = gameFor(SkillAxis.values.first);
    final history = [
      _entry(g, now, 80),
      _entry(g, now, 60),
      _entry(g, now.subtract(const Duration(days: 3)), 50),
      _entry(g, now.subtract(const Duration(days: 40)), 10),
    ];
    final week = dailyScores(history, days: 7, now: now);
    expect(week.length, 2);
    expect(week.last.$2, 700);
    expect(dailyScores(history, now: now).length, 3);
  });
}
