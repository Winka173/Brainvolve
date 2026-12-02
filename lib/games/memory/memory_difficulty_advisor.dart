import 'memory_grid_rules.dart';
import 'memory_session_store.dart';

enum MemoryRecommendationReason { increase, recover }

typedef MemoryRecommendation = ({
  MemoryTier tier,
  MemoryRecommendationReason reason,
  int sessions,
});

final class MemoryDifficultyAdvisor {
  const MemoryDifficultyAdvisor();

  static const historyLimit = 6;
  static const policyVersion = 1;
  static const _minimumComparable = 3;
  static const _promotionThreshold = .90;
  static const _recoveryThreshold = .62;
  static const _severeFailure = .30;

  MemoryRecommendation? recommend(Iterable<MemorySession> recentFirst) {
    final comparable = <double>[];
    MemoryTier? current;
    for (final session in recentFirst) {
      if (!session.selfPaced || !session.isComplete) continue;
      current ??= session.tier;
      if (session.tier != current) break;
      final run = session.toRun();
      comparable.add(
        (run.hits - run.falsePositives).clamp(0, run.targetCount) /
            run.targetCount,
      );
      if (comparable.length == historyLimit) break;
    }
    if (current == null || comparable.length < 2) return null;

    var weight = 1.0;
    var total = 0.0;
    var sum = 0.0;
    for (final quality in comparable) {
      sum += quality * weight;
      total += weight;
      weight *= .72;
    }
    final estimate = sum / total;
    final enough = comparable.length >= _minimumComparable;
    final stalled = comparable
        .take(2)
        .every((quality) => quality <= _severeFailure);

    if ((stalled || (enough && estimate <= _recoveryThreshold)) &&
        current.index > 0) {
      return (
        tier: MemoryTier.values[current.index - 1],
        reason: MemoryRecommendationReason.recover,
        sessions: comparable.length,
      );
    }
    if (enough &&
        estimate >= _promotionThreshold &&
        current.index + 1 < MemoryTier.values.length) {
      return (
        tier: MemoryTier.values[current.index + 1],
        reason: MemoryRecommendationReason.increase,
        sessions: comparable.length,
      );
    }
    return null;
  }
}
