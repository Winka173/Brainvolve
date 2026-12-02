part of 'memory_sql_store.dart';

Future<ProgressionBackup?> _exportProgression(_SessionDatabase db) async {
  final rewards = await db.customSelect('''
    SELECT game, session_id, completed_ms, points FROM training_rewards
    ORDER BY completed_ms, game, session_id LIMIT ${ProgressionBackup.maxRecords + 1}
  ''').get();
  final activities = await db.customSelect('''
    SELECT * FROM daily_training ORDER BY day, position LIMIT ${ProgressionBackup.maxRecords + 1}
  ''').get();
  if (rewards.length > ProgressionBackup.maxRecords ||
      activities.length > ProgressionBackup.maxRecords) {
    throw const BackupTooLarge();
  }
  if (rewards.isEmpty && activities.isEmpty) return null;
  return ProgressionBackup(
    rewards: rewards.map(
      (row) => (
        game: GameDefinition.byId[row.read<String>('game')]!,
        id: row.read<String>('session_id'),
        completedMs: row.read<int>('completed_ms'),
        points: row.read<int>('points'),
      ),
    ),
    activities: activities.map(_DailyTrainingSqlStore._readDailyActivity),
  );
}

Future<void> _restoreProgression(
  _SessionDatabase db,
  ProgressionBackup backup,
  RestoreMode mode,
) async {
  final rewards = backup.rewards.toList()
    ..sort((left, right) {
      final time = left.completedMs.compareTo(right.completedMs);
      if (time != 0) return time;
      final game = left.game.id.compareTo(right.game.id);
      return game != 0 ? game : left.id.compareTo(right.id);
    });
  await db.batch((batch) {
    for (final reward in rewards) {
      final day = TrainingProgress.dayOf(reward.completedMs);
      batch.customStatement(
        '''
        INSERT INTO training_rewards (game, session_id, completed_ms, day, points)
        VALUES (?, ?, ?, ?, CASE WHEN (
          SELECT coalesce(sum(points), 0) FROM training_rewards WHERE day = ?
        ) <= ? THEN ? ELSE 0 END)
        ON CONFLICT (game, session_id) DO NOTHING
      ''',
        [
          reward.game.id,
          reward.id,
          reward.completedMs,
          day,
          day,
          _rewardDayLimit - reward.points,
          reward.points,
        ],
      );
    }
  });

  final incoming = <int, List<DailyActivity>>{};
  for (final item in backup.activities) {
    incoming.putIfAbsent(item.day, () => []).add(item);
  }
  final existing = <int, List<DailyActivity>>{};
  final rows = await db
      .customSelect('SELECT * FROM daily_training ORDER BY day, position')
      .get();
  for (final row in rows) {
    final item = _DailyTrainingSqlStore._readDailyActivity(row);
    existing.putIfAbsent(item.day, () => []).add(item);
  }
  if (mode == RestoreMode.replace) {
    await db.customStatement('DELETE FROM daily_training');
  }
  await db.batch((batch) {
    for (final MapEntry(key: day, value: activities) in incoming.entries) {
      final current = existing[day];
      if (mode == RestoreMode.merge && current != null) {
        if (current.any((item) => item.revision != 0)) continue;
        if (activities.every(
          (item) =>
              item.state == DailyActivityState.ready &&
              current[item.position].game == item.game,
        )) {
          continue;
        }
        batch.customStatement('DELETE FROM daily_training WHERE day = ?', [
          day,
        ]);
      }
      for (final item in activities) {
        final previous = current?[item.position];
        final original =
            item.state == DailyActivityState.ready &&
            item.game == DailyTrainingPlan.scheduledGames(day)[item.position];
        batch.customStatement(
          '''
          INSERT INTO daily_training (day, position, version, game, seed, revision, state, session_id)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ''',
          [
            day,
            item.position,
            DailyTrainingPlan.version,
            item.game.id,
            item.seed,
            previous == null ? (original ? 0 : 1) : previous.revision + 1,
            item.state.name,
            item.sessionId,
          ],
        );
      }
    }
  });
}

Future<void> _detachUnavailableDailyLinks(_SessionDatabase db) =>
    db.customStatement('''
  UPDATE daily_training SET state = 'ready', session_id = NULL, revision = revision + 1
  WHERE state = 'started' AND NOT (
    (game = 'MEM01' AND EXISTS (
      SELECT 1 FROM memory_sessions WHERE id = daily_training.session_id
        AND seed = daily_training.seed AND completed_ms IS NULL
    )) OR EXISTS (
      SELECT 1 FROM reference_sessions WHERE game = daily_training.game
        AND id = daily_training.session_id AND completed_ms IS NULL
        AND json_extract(snapshot, '\$.seed') = daily_training.seed
    )
  )
''');
