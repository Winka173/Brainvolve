part of 'memory_sql_store.dart';

mixin _LogicProgressSql implements LogicSessionStore {
  Future<_SessionDatabase> _connect();
  Future<T> _transaction<T>(Future<T> Function(_SessionDatabase) action);

  @override
  Future<LogicSession?> activeLogic() async =>
      _readLogic(await _connect(), 'completed_ms IS NULL');

  @override
  Future<LogicSession?> latestLogicResult() async => _readLogic(
    await _connect(),
    'completed_ms IS NOT NULL ORDER BY completed_ms DESC, sequence DESC LIMIT 1',
  );

  @override
  Future<LogicSession> startLogic({
    required int seed,
    required LogicTier tier,
  }) => _transaction((db) async {
    final id =
        (await db
                .customSelect('SELECT lower(hex(randomblob(16))) AS id')
                .getSingle())
            .read<String>('id');
    final session = LogicSession(
      id: id,
      seed: seed,
      tier: tier,
      revision: 0,
      houses: List.filled(tier.count, null),
      pets: List.filled(tier.count, null),
      checked: false,
    );
    await db.customInsert(
      '''
          INSERT INTO reference_sessions (id, game, revision, snapshot, completed_ms)
          VALUES (?, ?, ?, ?, ?) ON CONFLICT DO NOTHING
          ''',
      variables: [
        Variable<String>(id),
        const Variable<String>(LogicPuzzle.gameId),
        const Variable<int>(0),
        Variable<String>(jsonEncode(session.toRow())),
        const Variable<int>(null),
      ],
    );
    return (await _readLogic(db, 'completed_ms IS NULL'))!;
  });

  @override
  Future<LogicSession> saveLogic(
    LogicSession previous, {
    required List<int?> houses,
    required List<int?> pets,
    required bool checked,
  }) {
    if (previous.completedMs != null) throw const LogicSessionConflict();
    final next = previous.advance(
      houses: houses,
      pets: pets,
      checked: checked,
      nowMs: DateTime.now().millisecondsSinceEpoch,
    );
    return _transaction((db) async {
      final updated = await db.customUpdate(
        '''
        UPDATE reference_sessions SET revision = ?, snapshot = ?, completed_ms = ?
        WHERE id = ? AND game = ? AND revision = ? AND snapshot = ? AND completed_ms IS NULL
        ''',
        variables: [
          Variable<int>(next.revision),
          Variable<String>(jsonEncode(next.toRow())),
          Variable<int>(next.completedMs),
          Variable<String>(previous.id),
          const Variable<String>(LogicPuzzle.gameId),
          Variable<int>(previous.revision),
          Variable<String>(jsonEncode(previous.toRow())),
        ],
      );
      if (updated == 1) return next;
      final saved = await _readLogic(db, 'id = ?', [
        Variable<String>(previous.id),
      ]);
      if (saved != null &&
          saved.revision == next.revision &&
          saved.seed == next.seed &&
          saved.tier == next.tier &&
          saved.checked == next.checked &&
          saved.sameAssignments(next)) {
        return saved;
      }
      throw const LogicSessionConflict();
    });
  }

  @override
  Future<void> discardLogic(LogicSession session) => _transaction((db) async {
    final removed = await db.customUpdate(
      '''
      DELETE FROM reference_sessions WHERE id = ? AND game = ? AND revision = ?
        AND snapshot = ? AND completed_ms IS NULL
      ''',
      variables: [
        Variable<String>(session.id),
        const Variable<String>(LogicPuzzle.gameId),
        Variable<int>(session.revision),
        Variable<String>(jsonEncode(session.toRow())),
      ],
      updateKind: UpdateKind.delete,
    );
    if (removed == 0 &&
        await _readLogic(db, 'id = ?', [Variable<String>(session.id)]) !=
            null) {
      throw const LogicSessionConflict();
    }
  });

  static Future<LogicSession?> _readLogic(
    _SessionDatabase db,
    String sql, [
    List<Variable> values = const [],
  ]) async {
    final row = await db
        .customSelect(
          'SELECT * FROM reference_sessions WHERE game = ? AND $sql',
          variables: [const Variable<String>(LogicPuzzle.gameId), ...values],
        )
        .getSingleOrNull();
    return row == null ? null : _decodeLogic(row);
  }

  static LogicSession _decodeLogic(QueryRow row) {
    final snapshot = row.read<String>('snapshot');
    if (snapshot.length > 4096) {
      throw const FormatException('Invalid reference checkpoint.');
    }
    final value = jsonDecode(snapshot);
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Invalid reference checkpoint.');
    }
    final decoded = LogicSession.decode(value);
    if (decoded.id != row.read<String>('id') ||
        decoded.revision != row.read<int>('revision') ||
        decoded.completedMs != row.readNullable<int>('completed_ms')) {
      throw const FormatException('Inconsistent reference checkpoint.');
    }
    return decoded;
  }

  Future<List<LogicSession>> _exportLogic(_SessionDatabase db) async {
    final rows = await db
        .customSelect(
          'SELECT * FROM reference_sessions WHERE game = ? ORDER BY sequence LIMIT ?',
          variables: [
            const Variable<String>(LogicPuzzle.gameId),
            const Variable<int>(ProgressBackup.maxSessions + 1),
          ],
        )
        .get();
    if (rows.length > ProgressBackup.maxSessions) throw const BackupTooLarge();
    return rows.map(_decodeLogic).toList();
  }

  Future<RestoreReport> _restoreLogic(
    _SessionDatabase db,
    List<LogicSession>? incoming,
    RestoreMode mode,
  ) async {
    if (incoming == null) return (added: 0, updated: 0, keptLocalActive: false);
    if (mode == RestoreMode.replace) {
      await db.customStatement(
        'DELETE FROM reference_sessions WHERE game = ?',
        [LogicPuzzle.gameId],
      );
      await _writeLogic(db, incoming);
      return (added: incoming.length, updated: 0, keptLocalActive: false);
    }

    final rows = await db
        .customSelect(
          '''
      SELECT * FROM reference_sessions WHERE game = ?
        AND (completed_ms IS NULL OR id IN (SELECT value FROM json_each(?)))
      ''',
          variables: [
            const Variable<String>(LogicPuzzle.gameId),
            Variable<String>(
              jsonEncode(incoming.map((session) => session.id).toList()),
            ),
          ],
        )
        .get();
    final local = {
      for (final row in rows) row.read<String>('id'): _decodeLogic(row),
    };
    var active = local.values
        .where((session) => session.completedMs == null)
        .firstOrNull
        ?.id;
    var added = 0;
    var updated = 0;
    var kept = false;
    final writes = <LogicSession>[];
    for (final entry in [
      ...incoming.where((session) => session.completedMs != null),
      ...incoming.where((session) => session.completedMs == null),
    ]) {
      final current = local[entry.id];
      if (current == null) {
        if (entry.completedMs == null && active != null) {
          kept = true;
          continue;
        }
        added++;
      } else {
        if (current.seed != entry.seed || current.tier != entry.tier) {
          throw const BackupConflict();
        }
        if (current.sameAssignments(entry) &&
            current.checked == entry.checked) {
          continue;
        }
        if (entry.revision == 0) continue;
        if (current.revision != 0) throw const BackupConflict();
        if (entry.completedMs != null && active == entry.id) active = null;
        updated++;
      }
      writes.add(entry);
    }
    await _writeLogic(db, writes);
    return (added: added, updated: updated, keptLocalActive: kept);
  }

  static Future<void> _writeLogic(
    _SessionDatabase db,
    Iterable<LogicSession> sessions,
  ) => db.batch((batch) {
    for (final session in sessions) {
      batch.customStatement(
        '''
            INSERT INTO reference_sessions (id, game, revision, snapshot, completed_ms)
            VALUES (?, ?, ?, ?, ?) ON CONFLICT(game, id) DO UPDATE SET revision = excluded.revision,
              snapshot = excluded.snapshot, completed_ms = excluded.completed_ms
            ''',
        [
          session.id,
          LogicPuzzle.gameId,
          session.revision,
          jsonEncode(session.toRow()),
          session.completedMs,
        ],
      );
    }
  });
}
