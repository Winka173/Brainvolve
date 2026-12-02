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

  Future<GardenSnapshot> _readGarden(_SessionDatabase db) async {
    final row = await db
        .customSelect(
          'SELECT revision, skills, snapshot, previous FROM garden_state WHERE id = 1',
        )
        .getSingle();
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
