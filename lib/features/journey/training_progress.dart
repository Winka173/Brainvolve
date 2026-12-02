final class TrainingProgress {
  TrainingProgress({
    required this.experience,
    required this.creditedSessions,
    required this.skillFamilies,
    required this.todayExperience,
  }) {
    if (experience < 0 ||
        creditedSessions < 0 ||
        skillFamilies < 0 ||
        skillFamilies > 10 ||
        todayExperience < 0 ||
        todayExperience > dailyLimit ||
        todayExperience > experience) {
      throw const FormatException('Invalid training progress.');
    }
  }

  static const version = 1;
  static const perCompletion = 10;
  static const dailyLimit = 50;
  static const millisecondsPerDay = 86400000;

  final int experience;
  final int creditedSessions;
  final int skillFamilies;
  final int todayExperience;

  static int dayOf(int completedMs) => completedMs ~/ millisecondsPerDay;

  static int threshold(int level) {
    RangeError.checkValueInInterval(level, 1, 1000000, 'level');
    final steps = level - 1;
    return steps * 50 + steps * (steps - 1) * 10;
  }

  int get level {
    var left = 1;
    var right = 1000000;
    while (left < right) {
      final middle = (left + right + 1) ~/ 2;
      if (threshold(middle) <= experience) {
        left = middle;
      } else {
        right = middle - 1;
      }
    }
    return left;
  }

  int get levelExperience => experience - threshold(level);
  int get levelRequirement => level == 1000000
      ? levelExperience
      : threshold(level + 1) - threshold(level);
}

abstract interface class TrainingProgressStore {
  Future<TrainingProgress> loadTrainingProgress();
}
