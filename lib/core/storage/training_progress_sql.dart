part of 'memory_sql_store.dart';

const _rewardPerSession = TrainingProgress.perCompletion;
const _rewardDayLimit = TrainingProgress.dailyLimit;
const _millisecondsPerDay = TrainingProgress.millisecondsPerDay;

mixin _TrainingProgressSqlStore implements TrainingProgressStore {
  Future<T> _transaction<T>(Future<T> Function(_SessionDatabase) action);

  @override
  Future<TrainingProgress> loadTrainingProgress() => _transaction((db) async {
    final day = TrainingProgress.dayOf(DateTime.now().millisecondsSinceEpoch);
    final totals = await db
        .customSelect(
          '''
      SELECT coalesce(sum(points), 0) AS experience,
        sum(CASE WHEN points > 0 THEN 1 ELSE 0 END) AS credited,
        coalesce(sum(CASE WHEN day = ? THEN points ELSE 0 END), 0) AS today
      FROM training_rewards
      ''',
          variables: [Variable<int>(day)],
        )
        .getSingle();
    final games = await db
        .customSelect('SELECT DISTINCT game FROM training_rewards')
        .get();
    final skills = {
      for (final row in games)
        ?GameDefinition.byId[row.read<String>('game')]?.primary,
    };
    return TrainingProgress(
      experience: totals.read<int>('experience'),
      creditedSessions: totals.readNullable<int>('credited') ?? 0,
      skillFamilies: skills.length,
      todayExperience: totals.read<int>('today'),
    );
  });
}

Future<void> _creditCompletion(
  _SessionDatabase db,
  String game,
  String id,
  int completedMs,
) async {
  final day = TrainingProgress.dayOf(completedMs);
  await db.customStatement(
    '''
    INSERT INTO training_rewards (game, session_id, completed_ms, day, points)
    VALUES (?, ?, ?, ?, CASE WHEN (
      SELECT coalesce(sum(points), 0) FROM training_rewards WHERE day = ?
    ) <= ? THEN ? ELSE 0 END)
    ON CONFLICT (game, session_id) DO NOTHING
    ''',
    [
      game,
      id,
      completedMs,
      day,
      day,
      _rewardDayLimit - _rewardPerSession,
      _rewardPerSession,
    ],
  );
  await _finishDailyActivity(db, game, id);
}

Future<void> _creditOlderCompletions(_SessionDatabase db) =>
    db.customStatement('''
  WITH complete AS (
    SELECT 'MEM01' AS game, id, completed_ms FROM memory_sessions
      WHERE completed_ms IS NOT NULL
    UNION ALL
    SELECT game, id, completed_ms FROM reference_sessions
      WHERE completed_ms IS NOT NULL
  ),
  candidates AS (
    SELECT complete.game, complete.id, complete.completed_ms,
      complete.completed_ms / $_millisecondsPerDay AS day
    FROM complete LEFT JOIN training_rewards AS existing
      ON existing.game = complete.game AND existing.session_id = complete.id
    WHERE existing.session_id IS NULL
  ),
  ordered AS (
    SELECT *,
      row_number() OVER (PARTITION BY day ORDER BY completed_ms, game, id) AS position
    FROM candidates
  ),
  credited AS (
    SELECT day, sum(points) AS used FROM training_rewards GROUP BY day
  )
  INSERT INTO training_rewards (game, session_id, completed_ms, day, points)
  SELECT ordered.game, ordered.id, ordered.completed_ms, ordered.day,
    CASE WHEN coalesce(credited.used, 0) + ordered.position * $_rewardPerSession <= $_rewardDayLimit
      THEN $_rewardPerSession ELSE 0 END
  FROM ordered LEFT JOIN credited ON ordered.day = credited.day
  ''');
