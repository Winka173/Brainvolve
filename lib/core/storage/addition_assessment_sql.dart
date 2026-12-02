part of 'memory_sql_store.dart';

const _additionAssessments = _ReferenceSessions(
  AdditionDeck.gameId,
  AdditionAssessment.decode,
  AdditionSessionConflict(),
  scope: _ReferenceScope.additionAssessment,
);

final class _AdditionAssessmentStore implements AdditionSessionStore {
  const _AdditionAssessmentStore(this._store);

  final MemorySqlStore _store;

  @override
  Future<AdditionSession?> activeAddition() async =>
      _additionAssessments.active(await _store._connect());

  @override
  Future<AdditionSession?> latestAdditionResult() async =>
      _additionAssessments.latest(await _store._connect());

  @override
  Future<List<AdditionSession>> recentAdditionResults({
    required int limit,
  }) async => _additionAssessments.recentCompleted(
    await _store._connect(),
    limit: limit,
  );

  @override
  Future<AdditionSession> startAddition({
    required int seed,
    required AdditionTier tier,
  }) async {
    if (tier != AdditionAssessment.tier) {
      throw ArgumentError.value(
        tier,
        'tier',
        'Assessment requires the Starter tier',
      );
    }
    return _store._transaction(
      (db) => _additionAssessments.begin(
        db,
        (id) =>
            AdditionSession(id: id, seed: seed, tier: tier, answers: const []),
      ),
    );
  }

  @override
  Future<AdditionSession> saveAddition(
    AdditionSession previous,
    int? response,
  ) {
    final next = previous.advance(
      response,
      DateTime.now().millisecondsSinceEpoch,
    );
    return _store._transaction(
      (db) => _additionAssessments.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardAddition(AdditionSession session) =>
      _store._transaction((db) => _additionAssessments.discard(db, session));
}
