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

  static const version = 1;

  /// Version 1 pool: every free game that opens with a seed. The order is
  /// fixed so that adding games later needs a new version.
  static const pool = [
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
    GameDefinition.oddOneOut,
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
    GameDefinition.anagram,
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

abstract interface class DailyChallengeStore {
  /// The best completed session of [game] that used [seed], if any.
  Future<HistoryEntry?> bestChallengeResult(GameDefinition game, int seed);
}
