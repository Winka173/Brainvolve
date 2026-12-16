import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import 'streak.dart';

enum AchievementKind {
  sessions,
  perfect,
  skillsTried,
  skillDepth,
  streak,
  hardTier,
  gamesTried,
}

/// One personal goal, measured only against the player's own history.
typedef Achievement = ({
  AchievementKind kind,
  int target,
  int progress,
  SkillAxis? skill,
});

extension AchievementState on Achievement {
  bool get earned => progress >= target;
}

const _sessionTargets = [1, 10, 50, 100, 500];
const _perfectTargets = [1, 10, 50];
const _streakTargets = [3, 7, 30, 100];
const _depthTarget = 10;
const _gamesTargets = [10, 50, 100, 185];

/// Builds the achievement list from completed sessions. Each family shows
/// its next unearned step (or the last one, once all are earned), so the
/// list stays short and always has a next goal.
List<Achievement> achievementsFrom(List<HistoryEntry> history, DateTime now) {
  Achievement step(AchievementKind kind, List<int> targets, int progress) {
    final target = targets.firstWhere(
      (t) => t > progress,
      orElse: () => targets.last,
    );
    return (kind: kind, target: target, progress: progress, skill: null);
  }

  final perfect = history.where((e) => e.score >= e.maximum).length;
  final bySkill = <SkillAxis, int>{};
  for (final entry in history) {
    bySkill.update(entry.game.primary, (n) => n + 1, ifAbsent: () => 1);
  }
  final hard = history.where((e) => e.tier == 'advanced').length;
  final streak = computeStreak([for (final e in history) e.completedAt], now);
  return [
    step(AchievementKind.sessions, _sessionTargets, history.length),
    step(
      AchievementKind.gamesTried,
      _gamesTargets,
      {for (final e in history) e.game}.length,
    ),
    step(AchievementKind.perfect, _perfectTargets, perfect),
    (
      kind: AchievementKind.skillsTried,
      target: SkillAxis.values.length,
      progress: bySkill.length,
      skill: null,
    ),
    step(AchievementKind.streak, _streakTargets, streak.days),
    (kind: AchievementKind.hardTier, target: 10, progress: hard, skill: null),
    for (final skill in SkillAxis.values)
      (
        kind: AchievementKind.skillDepth,
        target: _depthTarget,
        progress: bySkill[skill] ?? 0,
        skill: skill,
      ),
  ];
}

/// Average in-app score share (0 to 1) per skill over the latest
/// [perSkill] sessions of that skill; skills never played are absent.
Map<SkillAxis, double> skillProfile(
  List<HistoryEntry> history, {
  int perSkill = 20,
}) {
  final sorted = [...history]
    ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
  final shares = <SkillAxis, List<double>>{};
  for (final entry in sorted) {
    final list = shares.putIfAbsent(entry.game.primary, () => []);
    if (list.length < perSkill && entry.maximum > 0) {
      list.add(entry.score / entry.maximum);
    }
  }
  return {
    for (final MapEntry(:key, :value) in shares.entries)
      if (value.isNotEmpty) key: value.reduce((a, b) => a + b) / value.length,
  };
}
