part of 'memory_sql_store.dart';

mixin _GardenSqlStore implements GardenStore {
  Future<T> _transaction<T>(Future<T> Function(_SessionDatabase) action);

  @override
  Future<GardenSnapshot> openGarden() => _transaction(_openGarden);

  Future<GardenSnapshot> _openGarden(_SessionDatabase db) async {
    final rows = await db.customSelect('''
      SELECT 'MEM01' AS game WHERE EXISTS (
        SELECT 1 FROM memory_sessions WHERE completed_ms IS NOT NULL
      )
      UNION
      SELECT DISTINCT game FROM reference_sessions WHERE completed_ms IS NOT NULL
      ''').get();
    final skills = {
      for (final row in rows)
        ?GameDefinition.byId[row.read<String>('game')]?.primary,
    }.length;
    await db.customStatement(
      'INSERT INTO garden_state (id, skills) VALUES (1, ?) '
      'ON CONFLICT (id) DO UPDATE SET skills = max(skills, excluded.skills)',
      [skills],
    );
    return _readGarden(db);
  }

  Future<GardenSnapshot> _readGarden(_SessionDatabase db) async =>
      (await _findGarden(db))!;

  Future<GardenSnapshot?> _findGarden(_SessionDatabase db) async {
    final row = await db
        .customSelect(
          'SELECT revision, skills, snapshot, previous FROM garden_state WHERE id = 1',
        )
        .getSingleOrNull();
    if (row == null) return null;
    GardenLayout parse(String encoded) =>
        GardenLayout.decode(jsonDecode(encoded));
    final previous = row.readNullable<String>('previous');
    return GardenSnapshot(
      revision: row.read<int>('revision'),
      skills: row.read<int>('skills'),
      layout: parse(row.read<String>('snapshot')),
      previous: previous == null ? null : parse(previous),
    );
  }

  Future<GardenBackup?> _exportGarden(_SessionDatabase db) async {
    final saved = await _findGarden(db);
    if (saved == null || (saved.revision == 0 && saved.skills == 0)) {
      return null;
    }
    return GardenBackup.fromSnapshot(saved);
  }

  Future<void> _restoreGarden(
    _SessionDatabase db,
    GardenBackup incoming,
    RestoreMode mode,
  ) async {
    final current = await _findGarden(db);
    final keepLayout =
        mode == RestoreMode.merge && current != null && current.revision > 0;
    final layout = keepLayout ? current.layout : incoming.layout;
    final previous = keepLayout ? current.previous : incoming.previous;
    final skills = (current?.skills ?? 0) > incoming.skills
        ? current!.skills
        : incoming.skills;
    final encoded = jsonEncode(layout.toRows());
    final undo = previous == null ? null : jsonEncode(previous.toRows());
    if (current != null &&
        skills == current.skills &&
        encoded == jsonEncode(current.layout.toRows()) &&
        undo ==
            (current.previous == null
                ? null
                : jsonEncode(current.previous!.toRows()))) {
      return;
    }
    await db.customStatement(
      '''
      INSERT INTO garden_state (id, revision, skills, snapshot, previous)
      VALUES (1, 1, ?, ?, ?)
      ON CONFLICT (id) DO UPDATE SET revision = revision + 1,
        skills = excluded.skills, snapshot = excluded.snapshot, previous = excluded.previous
      ''',
      [skills, encoded, undo],
    );
  }

  @override
  Future<GardenSnapshot> saveGarden(
    GardenSnapshot previous,
    GardenLayout next,
  ) => _transaction((db) async {
    final current = await _readGarden(db);
    if (current.revision != previous.revision) {
      throw const GardenLayoutConflict();
    }
    if (next.placements.any(
      (placement) => placement.decor.skillsRequired > current.skills,
    )) {
      throw const FormatException('Garden placement is locked.');
    }
    final newValue = jsonEncode(next.toRows());
    final currentValue = jsonEncode(current.layout.toRows());
    if (newValue == currentValue) return current;
    await _writeGarden(db, newValue, currentValue);
    return _readGarden(db);
  });

  @override
  Future<GardenSnapshot> undoGarden(GardenSnapshot previous) =>
      _transaction((db) async {
        final current = await _readGarden(db);
        if (current.revision != previous.revision) {
          throw const GardenLayoutConflict();
        }
        if (current.previous case final layout?) {
          await _writeGarden(db, jsonEncode(layout.toRows()), null);
        }
        return _readGarden(db);
      });

  Future<void> _writeGarden(
    _SessionDatabase db,
    String layout,
    String? undoLayout,
  ) => db.customStatement(
    'UPDATE garden_state SET revision = revision + 1, snapshot = ?, previous = ? WHERE id = 1',
    [layout, undoLayout],
  );
}
