import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../../games/memory/memory_grid_rules.dart';
import '../../games/memory/memory_session_store.dart';

final class MemorySqlStore implements MemorySessionStore {
  MemorySqlStore(QueryExecutor executor) : this.open(() => executor);

  MemorySqlStore.open(this._open);

  final FutureOr<QueryExecutor> Function() _open;
  _SessionDatabase? _database;
  Future<_SessionDatabase>? _opening;

  Future<_SessionDatabase> _connect() async {
    if (_database case final database?) return database;
    final opening = _opening ??= Future.sync(_open).then(_SessionDatabase.new);
    try {
      return _database = await opening;
    } finally {
      if (identical(_opening, opening)) _opening = null;
    }
  }

  Future<void> close() async {
    final database = _database ?? await _opening;
    await database?.close();
  }

  Future<T> _transaction<T>(Future<T> Function(_SessionDatabase) action) async {
    final db = await _connect();
    return db.transaction(() => action(db));
  }

  @override
  Future<MemorySession?> active() => _read('WHERE completed_ms IS NULL');

  @override
  Future<MemorySession?> latestResult() =>
      _read('WHERE completed_ms IS NOT NULL ORDER BY sequence DESC LIMIT 1');

  @override
  Future<MemorySession> start({
    required int seed,
    required MemoryTier tier,
    required bool selfPaced,
  }) => _transaction((db) async {
    await db.customInsert(
      '''
      INSERT INTO memory_sessions
        (id, seed, generator_version, score_version, tier, self_paced, rounds, round_count)
      VALUES (lower(hex(randomblob(16))), ?, ?, ?, ?, ?, '[]', 0)
      ON CONFLICT DO NOTHING
      ''',
      variables: [
        Variable<int>(seed),
        const Variable<int>(MemoryBoard.generatorVersion),
        const Variable<int>(MemoryRoundResult.scoreVersion),
        Variable<String>(tier.name),
        Variable<int>(selfPaced ? 1 : 0),
      ],
    );
    return (await active())!;
  });

  @override
  Future<MemorySession> saveAnswer(MemorySession session, Set<int> answer) {
    if (session.isComplete) throw StateError('The session is complete.');
    final next = MemorySession(
      id: session.id,
      seed: session.seed,
      tier: session.tier,
      selfPaced: session.selfPaced,
      rounds: [...session.rounds, answer],
    );
    final previousRounds = _encodeRounds(session.rounds);
    final nextRounds = _encodeRounds(next.rounds);

    return _transaction((db) async {
      final updated = await db.customUpdate(
        '''
        UPDATE memory_sessions
           SET rounds = ?, round_count = ?, completed_ms = ?
         WHERE id = ? AND round_count = ? AND rounds = ? AND seed = ? AND tier = ?
           AND self_paced = ? AND generator_version = ? AND score_version = ?
           AND completed_ms IS NULL
        ''',
        variables: [
          Variable<String>(nextRounds),
          Variable<int>(next.completedRounds),
          Variable<int>(
            next.isComplete ? DateTime.now().millisecondsSinceEpoch : null,
          ),
          Variable<String>(session.id),
          Variable<int>(session.completedRounds),
          Variable<String>(previousRounds),
          Variable<int>(session.seed),
          Variable<String>(session.tier.name),
          Variable<int>(session.selfPaced ? 1 : 0),
          const Variable<int>(MemoryBoard.generatorVersion),
          const Variable<int>(MemoryRoundResult.scoreVersion),
        ],
      );
      if (updated == 1) return next;

      final saved = await _byId(session.id);
      // A lost acknowledgement can cause the exact same answer to be retried.
      if (saved != null &&
          saved.seed == next.seed &&
          saved.tier == next.tier &&
          saved.selfPaced == next.selfPaced &&
          _encodeRounds(saved.rounds) == nextRounds) {
        return saved;
      }
      throw const MemorySessionConflict();
    });
  }

  @override
  Future<void> discard(MemorySession session) => _transaction((db) async {
    final removed = await db.customUpdate(
      '''
      DELETE FROM memory_sessions WHERE id = ? AND round_count = ?
        AND rounds = ? AND completed_ms IS NULL
      ''',
      variables: [
        Variable<String>(session.id),
        Variable<int>(session.completedRounds),
        Variable<String>(_encodeRounds(session.rounds)),
      ],
      updateKind: UpdateKind.delete,
    );
    if (removed == 0 && await _byId(session.id) != null) {
      throw const MemorySessionConflict();
    }
  });

  Future<MemorySession?> _byId(String id) =>
      _read('WHERE id = ?', [Variable<String>(id)]);

  Future<MemorySession?> _read(
    String where, [
    List<Variable> variables = const [],
  ]) async {
    final db = await _connect();
    final row = await db
        .customSelect(
          'SELECT * FROM memory_sessions $where',
          variables: variables,
        )
        .getSingleOrNull();
    return row == null ? null : _decodeRow(row);
  }

  static String _encodeRounds(List<Set<int>> rounds) =>
      jsonEncode([for (final answer in rounds) (answer.toList()..sort())]);

  static MemorySession _decodeRow(QueryRow row) {
    final id = row.read<String>('id');
    final version = row.read<int>('generator_version');
    final scoreVersion = row.read<int>('score_version');
    final roundCount = row.read<int>('round_count');
    final encoded = row.read<String>('rounds');
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(id) ||
        version != MemoryBoard.generatorVersion ||
        scoreVersion != MemoryRoundResult.scoreVersion ||
        encoded.length > 512) {
      throw const FormatException('Unsupported Memory Grid checkpoint.');
    }
    final decoded = jsonDecode(encoded);
    if (decoded is! List ||
        decoded.length != roundCount ||
        roundCount > MemoryRun.roundCount) {
      throw const FormatException('Invalid saved round count.');
    }
    final rounds = <Set<int>>[];
    for (final answer in decoded) {
      if (answer is! List || answer.any((cell) => cell is! int)) {
        throw const FormatException('Invalid saved selection.');
      }
      final cells = answer.cast<int>().toSet();
      if (cells.length != answer.length) {
        throw const FormatException('Duplicate cell in saved selection.');
      }
      rounds.add(cells);
    }
    try {
      return MemorySession(
        id: id,
        seed: row.read<int>('seed'),
        tier: MemoryTier.values.byName(row.read<String>('tier')),
        selfPaced: row.read<int>('self_paced') == 1,
        rounds: rounds,
      );
    } on ArgumentError {
      throw const FormatException('Invalid saved Memory Grid session.');
    }
  }
}

final class _SessionDatabase extends GeneratedDatabase {
  _SessionDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) => transaction(() async {
      await customStatement('''
        CREATE TABLE memory_sessions (
          sequence INTEGER PRIMARY KEY,
          id TEXT UNIQUE NOT NULL,
          seed INTEGER NOT NULL CHECK (seed BETWEEN 1 AND ${MemoryBoard.maxSeed}),
          generator_version INTEGER NOT NULL,
          score_version INTEGER NOT NULL,
          tier TEXT NOT NULL,
          self_paced INTEGER NOT NULL CHECK (self_paced IN (0, 1)),
          rounds TEXT NOT NULL CHECK (length(rounds) <= 512 AND json_valid(rounds)),
          round_count INTEGER NOT NULL CHECK (round_count BETWEEN 0 AND ${MemoryRun.roundCount}),
          completed_ms INTEGER,
          CHECK ((round_count = ${MemoryRun.roundCount}) = (completed_ms IS NOT NULL))
        ) STRICT
      ''');
      await customStatement('''
        CREATE UNIQUE INDEX memory_one_active ON memory_sessions ((1))
        WHERE completed_ms IS NULL
      ''');
      await customStatement('''
        CREATE INDEX memory_completed_by_sequence ON memory_sessions (sequence DESC)
        WHERE completed_ms IS NOT NULL
      ''');
    }),
  );
}
