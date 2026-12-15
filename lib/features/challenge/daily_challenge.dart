import '../../core/storage/game_history.dart';
import '../../games/framework/game_definition.dart';
import '../../games/framework/seeded_random.dart';
import '../training/daily_training.dart';

/// One shared game and seed per local calendar day.
///
/// The day comes from the device's local date when the screen opens, so a
/// timezone change can show a different day's challenge. Challenges give no
/// extra rewards; the session earns its usual ones once, so changing the
/// clock cannot duplicate them.
final class DailyChallenge {
  const DailyChallenge({
    required this.day,
    required this.game,
    required this.seed,
  });

  factory DailyChallenge.forDate(DateTime local) {
    final day = DailyTrainingPlan.calendarDay(local);
    return DailyChallenge(day: day, game: gameFor(day), seed: seedFor(day));
  }

  static const version = 3;

  /// Version 3 pool: all 25 free games after the round 5 swap (Nonogram and
  /// Word Grid in place of Odd One Out and Anagram); version 2 had the old
  /// free set and version 1 left out Memory Grid, which could not open a set
  /// puzzle. The order is fixed so that changing games needs a new version.
  static const pool = [
    GameDefinition.memory,
    GameDefinition.logic,
    GameDefinition.color,
    GameDefinition.addition,
    GameDefinition.rotation,
    GameDefinition.reaction,
    GameDefinition.words,
    GameDefinition.water,
    GameDefinition.matrix,
    GameDefinition.dual,
    GameDefinition.sequence,
    GameDefinition.cardMatch,
    GameDefinition.numberSequence,
    GameDefinition.nonogram,
    GameDefinition.sudoku,
    GameDefinition.focusTarget,
    GameDefinition.visualSearch,
    GameDefinition.subtraction,
    GameDefinition.multiplication,
    GameDefinition.cubeCounting,
    GameDefinition.quickMatch,
    GameDefinition.hanoi,
    GameDefinition.shapeSequence,
    GameDefinition.taskSwitching,
    GameDefinition.wordGrid,
  ];

  final int day;
  final GameDefinition game;
  final int seed;

  DateTime get date => DateTime.fromMillisecondsSinceEpoch(
    day * Duration.millisecondsPerDay,
    isUtc: true,
  );

  /// Each pool game appears once per cycle, in a shuffled order per cycle,
  /// so the same game never repeats inside a cycle.
  static GameDefinition gameFor(int day) {
    final cycle = day ~/ pool.length;
    final order = [...pool];
    SeededRandom(
      1 + (cycle * 7919 + version * 104729) % 2000000000,
    ).shuffle(order);
    return order[day % pool.length];
  }

  /// A seed every game accepts, shared by everyone on the same local day.
  static int seedFor(int day) =>
      (day * 2654435761 + version * 40503) % 1000000000 + 1;
}

/// One shared game and seed per local week, Monday to Sunday.
///
/// Weeks follow the same local calendar policy as [DailyChallenge] and give
/// no extra rewards. The weekly game differs from the daily game of the
/// week's first day.
final class WeeklyChallenge {
  const WeeklyChallenge({
    required this.week,
    required this.game,
    required this.seed,
  });

  factory WeeklyChallenge.forDate(DateTime local) {
    final week = weekOf(DailyTrainingPlan.calendarDay(local));
    return WeeklyChallenge(
      week: week,
      game: gameFor(week),
      seed: seedFor(week),
    );
  }

  static const version = 2;

  /// Weeks since Monday 29 December 1969; day 0 was a Thursday.
  static int weekOf(int day) => (day + 3) ~/ 7;

  final int week;
  final GameDefinition game;
  final int seed;

  /// The Monday that starts this week.
  DateTime get start => DateTime.fromMillisecondsSinceEpoch(
    (week * 7 - 3) * Duration.millisecondsPerDay,
    isUtc: true,
  );

  static GameDefinition gameFor(int week) {
    final pool = DailyChallenge.pool;
    final cycle = week ~/ pool.length;
    final order = [...pool];
    SeededRandom(
      1 + (cycle * 6007 + version * 15485863) % 2000000000,
    ).shuffle(order);
    final game = order[week % pool.length];
    final daily = DailyChallenge.gameFor(week * 7 - 3);
    return game != daily ? game : order[(week + 1) % pool.length];
  }

  static int seedFor(int week) =>
      (week * 2246822519 + version * 3266489917) % 1000000000 + 1;
}

/// Finds completed sessions by the seed they used; Daily and Weekly
/// Challenge and Local Duel read results this way without extra tables.
abstract interface class DailyChallengeStore {
  /// The best completed session of [game] that used [seed], if any.
  Future<HistoryEntry?> bestChallengeResult(GameDefinition game, int seed);

  /// Completed sessions of [game] with [seed] finished at or after [since],
  /// oldest first.
  Future<List<HistoryEntry>> seededResultsSince(
    GameDefinition game,
    int seed,
    DateTime since,
  );

  /// The seed of [game]'s unfinished session, if one exists.
  Future<int?> unfinishedSeed(GameDefinition game);

  /// Deletes [game]'s unfinished session, if any; finished ones stay.
  Future<void> discardUnfinished(GameDefinition game);

  /// The saved run of a seeded [mode], if one is open.
  Future<Map<String, Object?>?> loadModeRun(GameMode mode);

  Future<void> saveModeRun(GameMode mode, Map<String, Object?> state);

  Future<void> clearModeRun(GameMode mode);
}
