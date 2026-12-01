part of 'memory_sql_store.dart';

mixin _ReferenceGameStore implements LogicSessionStore, ColorSessionStore {
  Future<_SessionDatabase> _connect();
  Future<T> _transaction<T>(Future<T> Function(_SessionDatabase) action);

  @override
  Future<LogicSession?> activeLogic() async =>
      _logicSessions.active(await _connect());

  @override
  Future<LogicSession?> latestLogicResult() async =>
      _logicSessions.latest(await _connect());

  @override
  Future<LogicSession> startLogic({
    required int seed,
    required LogicTier tier,
  }) => _transaction(
    (db) => _logicSessions.begin(
      db,
      (id) => LogicSession(
        id: id,
        seed: seed,
        tier: tier,
        revision: 0,
        houses: List.filled(tier.count, null),
        pets: List.filled(tier.count, null),
        checked: false,
      ),
    ),
  );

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
    return _transaction(
      (db) => _logicSessions.save(
        db,
        previous,
        next,
        (saved) =>
            saved.seed == next.seed &&
            saved.tier == next.tier &&
            saved.checked == next.checked &&
            saved.sameAssignments(next),
      ),
    );
  }

  @override
  Future<void> discardLogic(LogicSession session) =>
      _transaction((db) => _logicSessions.discard(db, session));

  @override
  Future<ColorSession?> activeColor() async =>
      _colorSessions.active(await _connect());

  @override
  Future<ColorSession?> latestColorResult() async =>
      _colorSessions.latest(await _connect());

  @override
  Future<ColorSession> startColor({
    required int seed,
    required ColorConflictTier tier,
    required bool timed,
    required bool shapeCue,
  }) => _transaction(
    (db) => _colorSessions.begin(
      db,
      (id) => ColorSession(
        id: id,
        seed: seed,
        tier: tier,
        timed: timed,
        shapeCue: shapeCue,
        responses: const [],
      ),
    ),
  );

  @override
  Future<ColorSession> saveColor(
    ColorSession session,
    ColorInk? choice, {
    required Duration? elapsed,
    required bool timingEligible,
  }) {
    final next = session.advance(
      choice,
      elapsed: elapsed,
      timingEligible: timingEligible,
      nowMs: DateTime.now().millisecondsSinceEpoch,
    );
    return _transaction(
      (db) => _colorSessions.save(db, session, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardColor(ColorSession session) =>
      _transaction((db) => _colorSessions.discard(db, session));
}
