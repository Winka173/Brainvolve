import '../../features/journey/training_progress.dart';
import '../../features/training/daily_training.dart';
import '../../games/framework/game_definition.dart';

typedef ArchivedReward = ({
  GameDefinition game,
  String id,
  int completedMs,
  int points,
});

final class ProgressionBackup {
  ProgressionBackup({
    required Iterable<ArchivedReward> rewards,
    required Iterable<DailyActivity> activities,
  }) : rewards = List.unmodifiable(rewards),
       activities = List.unmodifiable(activities) {
    if ((this.rewards.isEmpty && this.activities.isEmpty) ||
        this.rewards.length > maxRecords ||
        this.activities.length > maxRecords) {
      throw const FormatException('Invalid progression backup size.');
    }
    final rewardIds = <(GameDefinition, String)>{};
    final dailyPoints = <int, int>{};
    for (final reward in this.rewards) {
      if (!_validId.hasMatch(reward.id) ||
          reward.completedMs < 0 ||
          reward.completedMs > 253402300799999 ||
          (reward.points != 0 &&
              reward.points != TrainingProgress.perCompletion) ||
          !rewardIds.add((reward.game, reward.id))) {
        throw const FormatException('Invalid archived Journey reward.');
      }
      final day = TrainingProgress.dayOf(reward.completedMs);
      final points = dailyPoints.update(
        day,
        (used) => used + reward.points,
        ifAbsent: () => reward.points,
      );
      if (points > TrainingProgress.dailyLimit) {
        throw const FormatException(
          'Archived Journey rewards exceed the daily cap.',
        );
      }
    }

    final days = <int, Set<int>>{};
    final dailyGames = <(int, GameDefinition)>{};
    final linked = <(GameDefinition, String)>{};
    for (final activity in this.activities) {
      final id = activity.sessionId;
      final daySlots = days.putIfAbsent(activity.day, () => <int>{});
      if (activity.day < 0 ||
          activity.day > 2932896 ||
          activity.position < 0 ||
          activity.position >= DailyTrainingPlan.activityCount ||
          !DailyTrainingPlan.availableGames.contains(activity.game) ||
          activity.seed !=
              DailyTrainingPlan.seedFor(
                activity.day,
                activity.position,
                activity.game,
              ) ||
          !daySlots.add(activity.position) ||
          !dailyGames.add((activity.day, activity.game)) ||
          ((activity.state == DailyActivityState.started ||
                  activity.state == DailyActivityState.completed) !=
              (id != null)) ||
          (id != null &&
              (!_validId.hasMatch(id) || !linked.add((activity.game, id)))) ||
          (activity.state == DailyActivityState.completed &&
              !rewardIds.contains((activity.game, id)))) {
        throw const FormatException('Invalid archived daily activity.');
      }
    }
    if (days.values.any(
      (slots) => slots.length != DailyTrainingPlan.activityCount,
    )) {
      throw const FormatException('Incomplete day in progression backup.');
    }
  }

  factory ProgressionBackup.decode(Object? data) {
    final fields = _fields(data, const {'version', 'rewards', 'activities'});
    final rewards = fields['rewards'];
    final activities = fields['activities'];
    if (fields['version'] != 1 ||
        rewards is! List ||
        activities is! List ||
        rewards.length > maxRecords ||
        activities.length > maxRecords) {
      throw const FormatException('Unsupported progression backup.');
    }
    return ProgressionBackup(
      rewards: rewards.map((value) {
        final row = _fields(value, const {
          'game',
          'id',
          'completedMs',
          'points',
        });
        final id = row['id'];
        if (id is! String) {
          throw const FormatException('Invalid Journey reward ID.');
        }
        return (
          game: _game(row['game']),
          id: id,
          completedMs: _int(row['completedMs']),
          points: _int(row['points']),
        );
      }),
      activities: activities.map((value) {
        final row = _fields(value, const {
          'day',
          'position',
          'game',
          'seed',
          'state',
          'sessionId',
        });
        final states = DailyActivityState.values.where(
          (state) => state.name == row['state'],
        );
        final id = row['sessionId'];
        if (states.isEmpty || (id != null && id is! String)) {
          throw const FormatException('Invalid daily activity state.');
        }
        return DailyActivity(
          day: _int(row['day']),
          position: _int(row['position']),
          game: _game(row['game']),
          seed: _int(row['seed']),
          state: states.single,
          revision: 0,
          sessionId: id as String?,
        );
      }),
    );
  }

  /// Matches the multi-file backup set limit; one file holds at most
  /// [maxSingleFileRecords].
  static const maxRecords = 100000;
  static const maxSingleFileRecords = 10000;
  static final _validId = RegExp(r'^[0-9a-f]{32}$');

  final List<ArchivedReward> rewards;
  final List<DailyActivity> activities;

  int get planCount => activities.length ~/ DailyTrainingPlan.activityCount;

  Map<String, Object> toJson() => {
    'version': 1,
    'rewards': [
      for (final reward in rewards)
        {
          'game': reward.game.id,
          'id': reward.id,
          'completedMs': reward.completedMs,
          'points': reward.points,
        },
    ],
    'activities': [
      for (final item in activities)
        {
          'day': item.day,
          'position': item.position,
          'game': item.game.id,
          'seed': item.seed,
          'state': item.state.name,
          'sessionId': item.sessionId,
        },
    ],
  };

  static Map<String, dynamic> _fields(Object? data, Set<String> keys) {
    if (data is! Map<String, dynamic> ||
        data.length != keys.length ||
        !data.keys.every(keys.contains)) {
      throw const FormatException('Invalid progression backup fields.');
    }
    return data;
  }

  static GameDefinition _game(Object? data) {
    final game = GameDefinition.byId[data];
    if (game == null) throw const FormatException('Unknown progression game.');
    return game;
  }

  static int _int(Object? data) {
    if (data is! int) {
      throw const FormatException('Invalid progression backup number.');
    }
    return data;
  }
}
