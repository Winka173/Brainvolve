import 'dart:math' as math;

import '../../core/design/kids_mode.dart';
import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';

/// Practice score levels. A training score inside the app, not an IQ or a
/// medical measure.
enum BrainTier { beginner, intermediate, advanced, expert }

/// Lower bound of each tier on the 0–1000 scale.
const brainTierFloors = {
  BrainTier.beginner: 0,
  BrainTier.intermediate: 300,
  BrainTier.advanced: 550,
  BrainTier.expert: 800,
};

final class BrainScore {
  const BrainScore({
    required this.value,
    required this.tier,
    required this.pointsToNext,
    required this.weeklyChange,
    required this.skills,
  });

  /// 0 to 1000.
  final int value;
  final BrainTier tier;

  /// Points to the next tier, or null at Expert.
  final int? pointsToNext;

  /// Change against the score as it stood seven days ago.
  final int weeklyChange;

  /// Skill scores (0 to 1000) for skills that have been played.
  final Map<SkillAxis, int> skills;
}

double _tierWeight(String tier) => switch (tier) {
  'advanced' || 'hard' || 'expert' => 1.3,
  'standard' || 'medium' || 'normal' => 1.15,
  _ => 1.0,
};

/// Recent results count more: each older session weighs 0.9× the next.
Map<SkillAxis, int> skillScores(
  List<HistoryEntry> history, {
  DateTime? asOf,
  int perSkill = 20,
}) {
  final sorted = [
    for (final e in history)
      if (asOf == null || !e.completedAt.isAfter(asOf))
        if (e.maximum > 0) e,
  ]..sort((a, b) => b.completedAt.compareTo(a.completedAt));
  final weighted = <SkillAxis, (double sum, double weight, int count)>{};
  for (final entry in sorted) {
    final skill = entry.game.primary;
    final (sum, weight, count) = weighted[skill] ?? (0.0, 0.0, 0);
    if (count >= perSkill) continue;
    final w = math.pow(0.9, count).toDouble();
    final performance =
        (entry.score / entry.maximum).clamp(0.0, 1.0) * _tierWeight(entry.tier);
    weighted[skill] = (sum + performance * w, weight + w, count + 1);
  }
  return {
    for (final MapEntry(:key, :value) in weighted.entries)
      key: math.min(1000, (value.$1 / value.$2 * 770).round()),
  };
}

int _overall(Map<SkillAxis, int> skills) {
  if (skills.isEmpty) return 0;
  final mean = skills.values.reduce((a, b) => a + b) / skills.length;
  final breadth = math.pow(skills.length / SkillAxis.values.length, 0.3);
  return (mean * breadth).round().clamp(0, 1000);
}

BrainTier brainTierOf(int value) {
  var tier = BrainTier.beginner;
  for (final entry in brainTierFloors.entries) {
    if (value >= entry.value) tier = entry.key;
  }
  return tier;
}

BrainScore brainScore(List<HistoryEntry> all, {DateTime? now}) {
  // Kids-mode sessions allow a second try, so they never count here.
  final history = [
    for (final e in all)
      if (!isKidsSession(e.game.id, e.id)) e,
  ];
  final at = now ?? DateTime.now();
  final skills = skillScores(history, asOf: at);
  final value = _overall(skills);
  final skillsBefore = skillScores(
    history,
    asOf: at.subtract(const Duration(days: 7)),
  );
  // Nothing played a week ago: there is no baseline, so no weekly change
  // (otherwise the first session would read as "+score this week").
  final before = skillsBefore.isEmpty ? value : _overall(skillsBefore);
  final tier = brainTierOf(value);
  final next = tier == BrainTier.expert
      ? null
      : brainTierFloors[BrainTier.values[tier.index + 1]]! - value;
  return BrainScore(
    value: value,
    tier: tier,
    pointsToNext: next,
    weeklyChange: value - before,
    skills: skills,
  );
}

/// Average result (0 to 1000) of the sessions played on each day, oldest
/// first; days without play are absent.
List<(DateTime day, int score)> dailyScores(
  List<HistoryEntry> history, {
  int? days,
  DateTime? now,
}) {
  final at = now ?? DateTime.now();
  final today = DateTime(at.year, at.month, at.day);
  final from = days == null ? null : today.subtract(Duration(days: days - 1));
  final byDay = <DateTime, List<double>>{};
  for (final e in history) {
    if (e.maximum <= 0) continue;
    final d = e.completedAt.toLocal();
    final day = DateTime(d.year, d.month, d.day);
    if (from != null && day.isBefore(from)) continue;
    if (day.isAfter(today)) continue;
    byDay.putIfAbsent(day, () => []).add((e.score / e.maximum).clamp(0.0, 1.0));
  }
  final keys = byDay.keys.toList()..sort();
  return [
    for (final day in keys)
      (
        day,
        (byDay[day]!.reduce((a, b) => a + b) / byDay[day]!.length * 1000)
            .round(),
      ),
  ];
}
