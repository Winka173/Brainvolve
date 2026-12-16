import '../../games/framework/game_definition.dart';
import '../../games/language/word_language.dart';

enum DailyActivityState { ready, started, completed, skipped }

enum DailyActivityEdit { skip, replace }

final class DailyActivity {
  const DailyActivity({
    required this.day,
    required this.position,
    required this.game,
    required this.seed,
    required this.state,
    required this.revision,
    this.sessionId,
  });

  final int day;
  final int position;
  final GameDefinition game;
  final int seed;
  final DailyActivityState state;
  final int revision;
  final String? sessionId;

  bool get closed =>
      state == DailyActivityState.completed ||
      state == DailyActivityState.skipped;
}

final class DailyTrainingPlan {
  const DailyTrainingPlan({required this.day, required this.activities});

  final int day;
  final List<DailyActivity> activities;

  static const version = 1;
  static const activityCount = 3;
  static const availableGames = [
    GameDefinition.memory,
    GameDefinition.logic,
    GameDefinition.color,
    GameDefinition.addition,
    GameDefinition.rotation,
    GameDefinition.words,
    GameDefinition.water,
    GameDefinition.matrix,
    GameDefinition.dual,
  ];

  static int calendarDay(DateTime local) =>
      DateTime.utc(local.year, local.month, local.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;

  DateTime get date => DateTime.fromMillisecondsSinceEpoch(
    day * Duration.millisecondsPerDay,
    isUtc: true,
  );

  static List<GameDefinition> scheduledGames(int day) => [
    for (var position = 0; position < activityCount; position++)
      availableGames[(day + position * 4) % availableGames.length],
  ];

  static int seedFor(int day, int position, GameDefinition game) =>
      (day * 104729 + position * 193 + availableGames.indexOf(game) * 47) %
          1000000000 +
      1;

  int get completed => activities
      .where((entry) => entry.state == DailyActivityState.completed)
      .length;
  int get skipped => activities
      .where((entry) => entry.state == DailyActivityState.skipped)
      .length;
  bool get closed => completed + skipped == activities.length;
}

final class DailyTrainingChanged implements Exception {
  const DailyTrainingChanged();
}

final class DailyTrainingActiveGame implements Exception {
  const DailyTrainingActiveGame();
}

abstract interface class DailyTrainingStore {
  Future<DailyTrainingPlan> loadDailyTraining(DateTime localDate);

  /// [vietnameseWords] is the old switch; [wordLanguage], when given,
  /// picks the Word Builder content language instead.
  Future<void> startDailyActivity(
    DailyActivity activity, {
    required bool vietnameseWords,
    WordLanguage? wordLanguage,
  });
  Future<void> editDailyActivity(
    DailyActivity activity,
    DailyActivityEdit edit,
  );
}
