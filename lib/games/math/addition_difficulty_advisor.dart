import 'quick_addition_rules.dart';
import 'quick_addition_session.dart';

typedef AdditionRecommendation = ({
  AdditionTier tier,
  bool recovering,
  int sessions,
});

final class AdditionDifficultyAdvisor {
  const AdditionDifficultyAdvisor();

  static const historyLimit = 6;
  static const _promotionSessions = 3;
  static const _recoverySessions = 2;

  AdditionRecommendation? recommend(Iterable<AdditionSession> recentFirst) {
    AdditionTier? current;
    final seenSeeds = <int>{};
    final correctCounts = <int>[];
    for (final session in recentFirst.take(historyLimit)) {
      if (session.completedMs == null) continue;
      current ??= session.tier;
      if (session.tier != current) break;
      if (!seenSeeds.add(session.seed)) continue;
      correctCounts.add(session.replay().correct);
      if (correctCounts.length == _promotionSessions) break;
    }
    if (current == null) return null;
    final rounds = current.rounds;
    if (current.index > 0 &&
        correctCounts.length >= _recoverySessions &&
        correctCounts
            .take(_recoverySessions)
            .every((correct) => correct * 2 <= rounds)) {
      return (
        tier: AdditionTier.values[current.index - 1],
        recovering: true,
        sessions: _recoverySessions,
      );
    }
    if (current.index < AdditionTier.values.length - 1 &&
        correctCounts.length == _promotionSessions &&
        correctCounts.every((correct) => correct * 10 >= rounds * 9)) {
      return (
        tier: AdditionTier.values[current.index + 1],
        recovering: false,
        sessions: _promotionSessions,
      );
    }
    return null;
  }
}
