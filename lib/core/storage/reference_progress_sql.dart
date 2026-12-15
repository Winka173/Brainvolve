part of 'memory_sql_store.dart';

enum _ReferenceScope {
  training('reference'),
  additionAssessment('addition_assessment_v${AdditionAssessment.version}');

  const _ReferenceScope(this.indexPrefix);
  final String indexPrefix;

  String get table => '${indexPrefix}_sessions';
}

final class _ReferenceSessions<T extends ReferenceSession> {
  const _ReferenceSessions(
    this.game,
    this.decode,
    this.conflict, {
    this.scope = _ReferenceScope.training,
  });

  final String game;
  final T Function(Map<String, dynamic>) decode;
  final Exception conflict;
  final _ReferenceScope scope;

  String get _table => scope.table;

  Future<T?> active(_SessionDatabase db) => _read(db, 'completed_ms IS NULL');

  Future<T?> latest(_SessionDatabase db) => _read(
    db,
    'completed_ms IS NOT NULL ORDER BY completed_ms DESC, sequence DESC LIMIT 1',
  );

  Future<List<T>> recentCompleted(_SessionDatabase db, {required int limit}) {
    RangeError.checkValueInInterval(limit, 1, 100, 'limit');
    return _query(
      db,
      'completed_ms IS NOT NULL ORDER BY completed_ms DESC, sequence DESC LIMIT ?',
      [Variable<int>(limit)],
    ).map(_decodeRow).get();
  }

  Future<T> begin(_SessionDatabase db, T Function(String) create) async {
    final id =
        (await db
                .customSelect('SELECT lower(hex(randomblob(16))) AS id')
                .getSingle())
            .read<String>('id');
    final newSession = create(id);
    await db.customInsert(
      '''
      INSERT INTO $_table (id, game, revision, snapshot, completed_ms)
      VALUES (?, ?, ?, ?, ?) ON CONFLICT DO NOTHING
      ''',
      variables: [
        Variable<String>(id),
        Variable<String>(game),
        Variable<int>(newSession.revision),
        Variable<String>(jsonEncode(newSession.toRow())),
        Variable<int>(newSession.completedMs),
      ],
    );
    return (await active(db))!;
  }

  Future<T> save(
    _SessionDatabase db,
    T previous,
    T next,
    bool Function(T saved) sameRetry,
  ) async {
    final updated = await db.customUpdate(
      '''
      UPDATE $_table SET revision = ?, snapshot = ?, completed_ms = ?
      WHERE id = ? AND game = ? AND revision = ? AND snapshot = ? AND completed_ms IS NULL
      ''',
      variables: [
        Variable<int>(next.revision),
        Variable<String>(jsonEncode(next.toRow())),
        Variable<int>(next.completedMs),
        ..._match(previous),
      ],
    );
    if (updated == 1) {
      if (next.completedMs case final completedMs?
          when scope == _ReferenceScope.training) {
        await _creditCompletion(db, game, next.id, completedMs);
      }
      return next;
    }
    final saved = await _byId(db, previous.id);
    if ((saved, next) case (
      MeasuredReferenceSession local,
      MeasuredReferenceSession requested,
    ) when local.activeMs != requested.activeMs) {
      throw conflict;
    }
    if (saved != null && saved.revision == next.revision && sameRetry(saved)) {
      return saved;
    }
    throw conflict;
  }

  Future<void> discard(_SessionDatabase db, T session) async {
    final removed = await db.customUpdate(
      '''
      DELETE FROM $_table WHERE id = ? AND game = ? AND revision = ?
        AND snapshot = ? AND completed_ms IS NULL
      ''',
      variables: _match(session),
      updateKind: UpdateKind.delete,
    );
    if (removed == 0 && await _byId(db, session.id) != null) throw conflict;
  }

  List<Variable> _match(T session) => [
    Variable<String>(session.id),
    Variable<String>(game),
    Variable<int>(session.revision),
    Variable<String>(jsonEncode(session.toRow())),
  ];

  Future<T?> _byId(_SessionDatabase db, String id) =>
      _read(db, 'id = ?', [Variable<String>(id)]);

  Future<T?> _read(
    _SessionDatabase db,
    String clause, [
    List<Variable> values = const [],
  ]) async {
    final row = await _query(db, clause, values).getSingleOrNull();
    return row == null ? null : _decodeRow(row);
  }

  Selectable<QueryRow> _query(
    _SessionDatabase db,
    String clause,
    List<Variable> values,
  ) => db.customSelect(
    'SELECT * FROM $_table WHERE game = ? AND $clause',
    variables: [Variable<String>(game), ...values],
  );

  T _decodeRow(QueryRow row) {
    final snapshot = row.read<String>('snapshot');
    if (snapshot.length > 4096) {
      throw const FormatException('Invalid reference checkpoint.');
    }
    final value = jsonDecode(snapshot);
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Invalid reference checkpoint.');
    }
    final result = decode(value);
    if (result.id != row.read<String>('id') ||
        result.revision != row.read<int>('revision') ||
        result.completedMs != row.readNullable<int>('completed_ms')) {
      throw const FormatException('Inconsistent reference checkpoint.');
    }
    return result;
  }

  Future<List<T>> export(_SessionDatabase db) async {
    final rows = await db
        .customSelect(
          'SELECT * FROM $_table WHERE game = ? ORDER BY sequence LIMIT ?',
          variables: [
            Variable<String>(game),
            const Variable<int>(ProgressBackup.maxSetSessions + 1),
          ],
        )
        .get();
    if (rows.length > ProgressBackup.maxSetSessions) {
      throw const BackupTooLarge();
    }
    return rows.map(_decodeRow).toList();
  }

  Future<RestoreReport> restore(
    _SessionDatabase db,
    List<T>? incoming,
    RestoreMode mode,
    bool Function(T current, T incoming) shouldAdvance,
  ) async {
    if (incoming == null) return (added: 0, updated: 0, keptLocalActive: false);
    if (mode == RestoreMode.replace) {
      await db.customStatement('DELETE FROM $_table WHERE game = ?', [game]);
      await _write(db, incoming);
      return (added: incoming.length, updated: 0, keptLocalActive: false);
    }

    final rows = await db
        .customSelect(
          '''
      SELECT * FROM $_table WHERE game = ?
        AND (completed_ms IS NULL OR id IN (SELECT value FROM json_each(?)))
      ''',
          variables: [
            Variable<String>(game),
            Variable<String>(
              jsonEncode(incoming.map((session) => session.id).toList()),
            ),
          ],
        )
        .get();
    final local = {
      for (final row in rows) row.read<String>('id'): _decodeRow(row),
    };
    var active = local.values
        .where((session) => session.completedMs == null)
        .firstOrNull
        ?.id;
    var added = 0;
    var updated = 0;
    var kept = false;
    final writes = <T>[];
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
        if (!shouldAdvance(current, entry)) continue;
        if (entry.completedMs != null && active == entry.id) active = null;
        updated++;
      }
      writes.add(entry);
    }
    await _write(db, writes);
    return (added: added, updated: updated, keptLocalActive: kept);
  }

  Future<void> _write(_SessionDatabase db, Iterable<T> sessions) =>
      db.batch((batch) {
        for (final session in sessions) {
          batch.customStatement(
            '''
        INSERT INTO $_table (id, game, revision, snapshot, completed_ms)
        VALUES (?, ?, ?, ?, ?) ON CONFLICT(game, id) DO UPDATE SET revision = excluded.revision,
          snapshot = excluded.snapshot, completed_ms = excluded.completed_ms
        ''',
            [
              session.id,
              game,
              session.revision,
              jsonEncode(session.toRow()),
              session.completedMs,
            ],
          );
        }
      });
}

final _logicSessions = _ReferenceSessions(
  LogicPuzzle.gameId,
  LogicSession.decode,
  const LogicSessionConflict(),
);
final _colorSessions = _ReferenceSessions(
  ColorConflictDeck.gameId,
  ColorSession.decode,
  const ColorSessionConflict(),
);

final _additionSessions = _ReferenceSessions(
  AdditionDeck.gameId,
  AdditionSession.decode,
  const AdditionSessionConflict(),
);

final _rotationSessions = _ReferenceSessions(
  RotationPuzzle.gameId,
  RotationSession.decode,
  const RotationSessionConflict(),
);

final _reactionSessions = _ReferenceSessions(
  ReactionPlan.gameId,
  ReactionSession.decode,
  const ReactionSessionConflict(),
);

final _wordSessions = _ReferenceSessions(
  WordBoard.gameId,
  WordSession.decode,
  const WordSessionConflict(),
);

final _waterSessions = _ReferenceSessions(
  WaterPuzzle.gameId,
  WaterSession.decode,
  const WaterSessionConflict(),
);

final _storyRecalls = _ReferenceSessions(
  StoryRecallDeck.gameId,
  StoryRecallSession.decode,
  const StoryRecallConflict(),
);

final _wordRecalls = _ReferenceSessions(
  WordRecallDeck.gameId,
  WordRecallSession.decode,
  const WordRecallConflict(),
);

final _dualMemorySessions = _ReferenceSessions(
  DualMemoryDeck.gameId,
  DualMemorySession.decode,
  const DualMemoryConflict(),
);

final _visualSnapshots = _ReferenceSessions(
  VisualSnapshotDeck.gameId,
  VisualSnapshotSession.decode,
  const VisualSnapshotConflict(),
);

final _locationRecalls = _ReferenceSessions(
  LocationRecallDeck.gameId,
  LocationRecallSession.decode,
  const LocationRecallConflict(),
);

final _memoryMatrices = _ReferenceSessions(
  MemoryMatrixDeck.gameId,
  MemoryMatrixSession.decode,
  const MemoryMatrixConflict(),
);

final _nBackSessions = _ReferenceSessions(
  NBackDeck.gameId,
  NBackSession.decode,
  const NBackConflict(),
);

final _symbolSequenceSessions = _ReferenceSessions(
  SymbolSequenceDeck.gameId,
  SymbolSequenceSession.decode,
  const SymbolSequenceConflict(),
);

final _truthLiesSessions = _ReferenceSessions(
  TruthLiesDeck.gameId,
  TruthLiesSession.decode,
  const TruthLiesConflict(),
);

final _constraintPuzzleSessions = _ReferenceSessions(
  ConstraintPuzzleDeck.gameId,
  ConstraintPuzzleSession.decode,
  const ConstraintPuzzleConflict(),
);

final _codeBreakerSessions = _ReferenceSessions(
  CodeBreakerDeck.gameId,
  CodeBreakerSession.decode,
  const CodeBreakerConflict(),
);

final _balanceLogicSessions = _ReferenceSessions(
  BalanceLogicDeck.gameId,
  BalanceLogicSession.decode,
  const BalanceLogicConflict(),
);

final _orderPuzzleSessions = _ReferenceSessions(
  OrderPuzzleDeck.gameId,
  OrderPuzzleSession.decode,
  const OrderPuzzleConflict(),
);

final _deductionCardsSessions = _ReferenceSessions(
  DeductionCardsDeck.gameId,
  DeductionCardsSession.decode,
  const DeductionCardsConflict(),
);

final _booleanChallengeSessions = _ReferenceSessions(
  BooleanChallengeDeck.gameId,
  BooleanChallengeSession.decode,
  const BooleanChallengeConflict(),
);

final _logicGatesSessions = _ReferenceSessions(
  LogicGatesDeck.gameId,
  LogicGatesSession.decode,
  const LogicGatesConflict(),
);

final _setTheorySessions = _ReferenceSessions(
  SetTheoryDeck.gameId,
  SetTheorySession.decode,
  const SetTheoryConflict(),
);

final _shapeDeductionSessions = _ReferenceSessions(
  ShapeDeductionDeck.gameId,
  ShapeDeductionSession.decode,
  const ShapeDeductionConflict(),
);

final _riverCrossingSessions = _ReferenceSessions(
  RiverCrossingDeck.gameId,
  RiverCrossingSession.decode,
  const RiverCrossingConflict(),
);

final _knightsTourSessions = _ReferenceSessions(
  KnightsTourDeck.gameId,
  KnightsTourSession.decode,
  const KnightsTourConflict(),
);

final _dominoLogicSessions = _ReferenceSessions(
  DominoLogicDeck.gameId,
  DominoLogicSession.decode,
  const DominoLogicConflict(),
);

final _ruleDiscoverySessions = _ReferenceSessions(
  RuleDiscoveryDeck.gameId,
  RuleDiscoverySession.decode,
  const RuleDiscoveryConflict(),
);

final _detectiveLogicSessions = _ReferenceSessions(
  DetectiveLogicDeck.gameId,
  DetectiveLogicSession.decode,
  const DetectiveLogicConflict(),
);

final _movingTargetSessions = _ReferenceSessions(
  MovingTargetDeck.gameId,
  MovingTargetSession.decode,
  const MovingTargetConflict(),
);

final _differenceHuntSessions = _ReferenceSessions(
  DifferenceHuntDeck.gameId,
  DifferenceHuntSession.decode,
  const DifferenceHuntConflict(),
);

final _symbolScannerSessions = _ReferenceSessions(
  SymbolScannerDeck.gameId,
  SymbolScannerSession.decode,
  const SymbolScannerConflict(),
);

final _focusShiftSessions = _ReferenceSessions(
  FocusShiftDeck.gameId,
  FocusShiftSession.decode,
  const FocusShiftConflict(),
);

final _targetCountingSessions = _ReferenceSessions(
  TargetCountingDeck.gameId,
  TargetCountingSession.decode,
  const TargetCountingConflict(),
);

final _ignoreNoiseSessions = _ReferenceSessions(
  IgnoreNoiseDeck.gameId,
  IgnoreNoiseSession.decode,
  const IgnoreNoiseConflict(),
);

final _selectiveAttentionSessions = _ReferenceSessions(
  SelectiveAttentionDeck.gameId,
  SelectiveAttentionSession.decode,
  const SelectiveAttentionConflict(),
);

final _signalWatchSessions = _ReferenceSessions(
  SignalWatchDeck.gameId,
  SignalWatchSession.decode,
  const SignalWatchConflict(),
);

final _trailConnectSessions = _ReferenceSessions(
  TrailConnectDeck.gameId,
  TrailConnectSession.decode,
  const TrailConnectConflict(),
);

final _peripheralFocusSessions = _ReferenceSessions(
  PeripheralFocusDeck.gameId,
  PeripheralFocusSession.decode,
  const PeripheralFocusConflict(),
);

final _visualFilterSessions = _ReferenceSessions(
  VisualFilterDeck.gameId,
  VisualFilterSession.decode,
  const VisualFilterConflict(),
);

final _attentionSwitchSessions = _ReferenceSessions(
  AttentionSwitchDeck.gameId,
  AttentionSwitchSession.decode,
  const AttentionSwitchConflict(),
);

final _divisionMasterSessions = _ReferenceSessions(
  DivisionMasterDeck.gameId,
  DivisionMasterSession.decode,
  const DivisionMasterConflict(),
);

final _numberBalanceSessions = _ReferenceSessions(
  NumberBalanceDeck.gameId,
  NumberBalanceSession.decode,
  const NumberBalanceConflict(),
);

final _equationBuilderSessions = _ReferenceSessions(
  EquationBuilderDeck.gameId,
  EquationBuilderSession.decode,
  const EquationBuilderConflict(),
);

final _missingNumberSessions = _ReferenceSessions(
  MissingNumberDeck.gameId,
  MissingNumberSession.decode,
  const MissingNumberConflict(),
);

final _mathSprintSessions = _ReferenceSessions(
  MathSprintDeck.gameId,
  MathSprintSession.decode,
  const MathSprintConflict(),
);

final _fractionMatchSessions = _ReferenceSessions(
  FractionMatchDeck.gameId,
  FractionMatchSession.decode,
  const FractionMatchConflict(),
);

final _percentageChallengeSessions = _ReferenceSessions(
  PercentageChallengeDeck.gameId,
  PercentageChallengeSession.decode,
  const PercentageChallengeConflict(),
);

final _estimationSessions = _ReferenceSessions(
  EstimationDeck.gameId,
  EstimationSession.decode,
  const EstimationConflict(),
);

final _numberTowerSessions = _ReferenceSessions(
  NumberTowerDeck.gameId,
  NumberTowerSession.decode,
  const NumberTowerConflict(),
);

final _mentalArithmeticSessions = _ReferenceSessions(
  MentalArithmeticDeck.gameId,
  MentalArithmeticSession.decode,
  const MentalArithmeticConflict(),
);

final _numberSortingSessions = _ReferenceSessions(
  NumberSortingDeck.gameId,
  NumberSortingSession.decode,
  const NumberSortingConflict(),
);

final _targetNumberSessions = _ReferenceSessions(
  TargetNumberDeck.gameId,
  TargetNumberSession.decode,
  const TargetNumberConflict(),
);

final _primeHunterSessions = _ReferenceSessions(
  PrimeHunterDeck.gameId,
  PrimeHunterSession.decode,
  const PrimeHunterConflict(),
);

final _mathMatrixSessions = _ReferenceSessions(
  MathMatrixDeck.gameId,
  MathMatrixSession.decode,
  const MathMatrixConflict(),
);

final _ratioPuzzleSessions = _ReferenceSessions(
  RatioPuzzleDeck.gameId,
  RatioPuzzleSession.decode,
  const RatioPuzzleConflict(),
);

final _arithmeticPathSessions = _ReferenceSessions(
  ArithmeticPathDeck.gameId,
  ArithmeticPathSession.decode,
  const ArithmeticPathConflict(),
);

final _financialMathSessions = _ReferenceSessions(
  FinancialMathDeck.gameId,
  FinancialMathSession.decode,
  const FinancialMathConflict(),
);

final _mirrorImageSessions = _ReferenceSessions(
  MirrorImageDeck.gameId,
  MirrorImageSession.decode,
  const MirrorImageConflict(),
);

final _paperFoldingSessions = _ReferenceSessions(
  PaperFoldingDeck.gameId,
  PaperFoldingSession.decode,
  const PaperFoldingConflict(),
);

final _tangramSessions = _ReferenceSessions(
  TangramDeck.gameId,
  TangramSession.decode,
  const TangramConflict(),
);

final _shapeAssemblySessions = _ReferenceSessions(
  ShapeAssemblyDeck.gameId,
  ShapeAssemblySession.decode,
  const ShapeAssemblyConflict(),
);

final _perspectiveMatchSessions = _ReferenceSessions(
  PerspectiveMatchDeck.gameId,
  PerspectiveMatchSession.decode,
  const PerspectiveMatchConflict(),
);

final _threeDRotationSessions = _ReferenceSessions(
  ThreeDRotationDeck.gameId,
  ThreeDRotationSession.decode,
  const ThreeDRotationConflict(),
);

final _shadowMatchSessions = _ReferenceSessions(
  ShadowMatchDeck.gameId,
  ShadowMatchSession.decode,
  const ShadowMatchConflict(),
);

final _blockConstructionSessions = _ReferenceSessions(
  BlockConstructionDeck.gameId,
  BlockConstructionSession.decode,
  const BlockConstructionConflict(),
);

final _mazeNavigationSessions = _ReferenceSessions(
  MazeNavigationDeck.gameId,
  MazeNavigationSession.decode,
  const MazeNavigationConflict(),
);

final _objectOrientationSessions = _ReferenceSessions(
  ObjectOrientationDeck.gameId,
  ObjectOrientationSession.decode,
  const ObjectOrientationConflict(),
);

final _spatialGridSessions = _ReferenceSessions(
  SpatialGridDeck.gameId,
  SpatialGridSession.decode,
  const SpatialGridConflict(),
);

final _shapeTransformationSessions = _ReferenceSessions(
  ShapeTransformationDeck.gameId,
  ShapeTransformationSession.decode,
  const ShapeTransformationConflict(),
);

final _isometricBuilderSessions = _ReferenceSessions(
  IsometricBuilderDeck.gameId,
  IsometricBuilderSession.decode,
  const IsometricBuilderConflict(),
);

final _colorRushSessions = _ReferenceSessions(
  ColorRushDeck.gameId,
  ColorRushSession.decode,
  const ColorRushConflict(),
);

final _rapidSortingSessions = _ReferenceSessions(
  RapidSortingDeck.gameId,
  RapidSortingSession.decode,
  const RapidSortingConflict(),
);

final _symbolSprintSessions = _ReferenceSessions(
  SymbolSprintDeck.gameId,
  SymbolSprintSession.decode,
  const SymbolSprintConflict(),
);

final _flashCompareSessions = _ReferenceSessions(
  FlashCompareDeck.gameId,
  FlashCompareSession.decode,
  const FlashCompareConflict(),
);

final _speedDecisionSessions = _ReferenceSessions(
  SpeedDecisionDeck.gameId,
  SpeedDecisionSession.decode,
  const SpeedDecisionConflict(),
);

final _numberRushSessions = _ReferenceSessions(
  NumberRushDeck.gameId,
  NumberRushSession.decode,
  const NumberRushConflict(),
);

final _directionRushSessions = _ReferenceSessions(
  DirectionRushDeck.gameId,
  DirectionRushSession.decode,
  const DirectionRushConflict(),
);

final _reflexSwitchSessions = _ReferenceSessions(
  ReflexSwitchDeck.gameId,
  ReflexSwitchSession.decode,
  const ReflexSwitchConflict(),
);

final _colorPatternSessions = _ReferenceSessions(
  ColorPatternDeck.gameId,
  ColorPatternSession.decode,
  const ColorPatternConflict(),
);

final _rhythmPatternSessions = _ReferenceSessions(
  RhythmPatternDeck.gameId,
  RhythmPatternSession.decode,
  const RhythmPatternConflict(),
);

final _symmetrySessions = _ReferenceSessions(
  SymmetryDeck.gameId,
  SymmetrySession.decode,
  const SymmetryConflict(),
);

final _patternCompletionSessions = _ReferenceSessions(
  PatternCompletionDeck.gameId,
  PatternCompletionSession.decode,
  const PatternCompletionConflict(),
);

final _mosaicMatchSessions = _ReferenceSessions(
  MosaicMatchDeck.gameId,
  MosaicMatchSession.decode,
  const MosaicMatchConflict(),
);

final _fractalPatternSessions = _ReferenceSessions(
  FractalPatternDeck.gameId,
  FractalPatternSession.decode,
  const FractalPatternConflict(),
);

final _tilePatternSessions = _ReferenceSessions(
  TilePatternDeck.gameId,
  TilePatternSession.decode,
  const TilePatternConflict(),
);

final _visualAnalogySessions = _ReferenceSessions(
  VisualAnalogyDeck.gameId,
  VisualAnalogySession.decode,
  const VisualAnalogyConflict(),
);

final _gridTransformationSessions = _ReferenceSessions(
  GridTransformationDeck.gameId,
  GridTransformationSession.decode,
  const GridTransformationConflict(),
);

final _hiddenRuleSessions = _ReferenceSessions(
  HiddenRuleDeck.gameId,
  HiddenRuleSession.decode,
  const HiddenRuleConflict(),
);

final _patternSortingSessions = _ReferenceSessions(
  PatternSortingDeck.gameId,
  PatternSortingSession.decode,
  const PatternSortingConflict(),
);

final _sequenceEvolutionSessions = _ReferenceSessions(
  SequenceEvolutionDeck.gameId,
  SequenceEvolutionSession.decode,
  const SequenceEvolutionConflict(),
);

final _multiAttributeSessions = _ReferenceSessions(
  MultiAttributeDeck.gameId,
  MultiAttributeSession.decode,
  const MultiAttributeConflict(),
);

final _pipeConnectSessions = _ReferenceSessions(
  PipeConnectDeck.gameId,
  PipeConnectSession.decode,
  const PipeConnectConflict(),
);

final _flowNetworkSessions = _ReferenceSessions(
  FlowNetworkDeck.gameId,
  FlowNetworkSession.decode,
  const FlowNetworkConflict(),
);

final _sokobanSessions = _ReferenceSessions(
  SokobanDeck.gameId,
  SokobanSession.decode,
  const SokobanConflict(),
);

final _unblockSessions = _ReferenceSessions(
  UnblockDeck.gameId,
  UnblockSession.decode,
  const UnblockConflict(),
);

final _resourcePlannerSessions = _ReferenceSessions(
  ResourcePlannerDeck.gameId,
  ResourcePlannerSession.decode,
  const ResourcePlannerConflict(),
);

final _routeOptimizerSessions = _ReferenceSessions(
  RouteOptimizerDeck.gameId,
  RouteOptimizerSession.decode,
  const RouteOptimizerConflict(),
);

final _bridgeBuilderSessions = _ReferenceSessions(
  BridgeBuilderDeck.gameId,
  BridgeBuilderSession.decode,
  const BridgeBuilderConflict(),
);

final _circuitPuzzleSessions = _ReferenceSessions(
  CircuitPuzzleDeck.gameId,
  CircuitPuzzleSession.decode,
  const CircuitPuzzleConflict(),
);

final _slidingPuzzleSessions = _ReferenceSessions(
  SlidingPuzzleDeck.gameId,
  SlidingPuzzleSession.decode,
  const SlidingPuzzleConflict(),
);

final _trafficControlSessions = _ReferenceSessions(
  TrafficControlDeck.gameId,
  TrafficControlSession.decode,
  const TrafficControlConflict(),
);

final _gearPuzzleSessions = _ReferenceSessions(
  GearPuzzleDeck.gameId,
  GearPuzzleSession.decode,
  const GearPuzzleConflict(),
);

final _chainReactionSessions = _ReferenceSessions(
  ChainReactionDeck.gameId,
  ChainReactionSession.decode,
  const ChainReactionConflict(),
);

final _limitedMovesSessions = _ReferenceSessions(
  LimitedMovesDeck.gameId,
  LimitedMovesSession.decode,
  const LimitedMovesConflict(),
);

final _splitAttentionSessions = _ReferenceSessions(
  SplitAttentionDeck.gameId,
  SplitAttentionSession.decode,
  const SplitAttentionConflict(),
);

final _airTrafficSessions = _ReferenceSessions(
  AirTrafficDeck.gameId,
  AirTrafficSession.decode,
  const AirTrafficConflict(),
);

final _trainDispatcherSessions = _ReferenceSessions(
  TrainDispatcherDeck.gameId,
  TrainDispatcherSession.decode,
  const TrainDispatcherConflict(),
);

final _kitchenManagerSessions = _ReferenceSessions(
  KitchenManagerDeck.gameId,
  KitchenManagerSession.decode,
  const KitchenManagerConflict(),
);

final _dualArithmeticSessions = _ReferenceSessions(
  DualArithmeticDeck.gameId,
  DualArithmeticSession.decode,
  const DualArithmeticConflict(),
);

final _signalManagerSessions = _ReferenceSessions(
  SignalManagerDeck.gameId,
  SignalManagerSession.decode,
  const SignalManagerConflict(),
);

final _memoryReactionSessions = _ReferenceSessions(
  MemoryReactionDeck.gameId,
  MemoryReactionSession.decode,
  const MemoryReactionConflict(),
);

final _controlCenterSessions = _ReferenceSessions(
  ControlCenterDeck.gameId,
  ControlCenterSession.decode,
  const ControlCenterConflict(),
);

final _synonymMatchSessions = _ReferenceSessions(
  SynonymMatchDeck.gameId,
  SynonymMatchSession.decode,
  const SynonymMatchConflict(),
);

final _antonymMatchSessions = _ReferenceSessions(
  AntonymMatchDeck.gameId,
  AntonymMatchSession.decode,
  const AntonymMatchConflict(),
);

final _wordAssociationSessions = _ReferenceSessions(
  WordAssociationDeck.gameId,
  WordAssociationSession.decode,
  const WordAssociationConflict(),
);

final _sentenceOrderSessions = _ReferenceSessions(
  SentenceOrderDeck.gameId,
  SentenceOrderSession.decode,
  const SentenceOrderConflict(),
);

final _missingWordSessions = _ReferenceSessions(
  MissingWordDeck.gameId,
  MissingWordSession.decode,
  const MissingWordConflict(),
);

final _readingSprintSessions = _ReferenceSessions(
  ReadingSprintDeck.gameId,
  ReadingSprintSession.decode,
  const ReadingSprintConflict(),
);

final _readingComprehensionSessions = _ReferenceSessions(
  ReadingComprehensionDeck.gameId,
  ReadingComprehensionSession.decode,
  const ReadingComprehensionConflict(),
);

final _vocabularyRecallSessions = _ReferenceSessions(
  VocabularyRecallDeck.gameId,
  VocabularyRecallSession.decode,
  const VocabularyRecallConflict(),
);

final _spellingChallengeSessions = _ReferenceSessions(
  SpellingChallengeDeck.gameId,
  SpellingChallengeSession.decode,
  const SpellingChallengeConflict(),
);

final _grammarFixSessions = _ReferenceSessions(
  GrammarFixDeck.gameId,
  GrammarFixSession.decode,
  const GrammarFixConflict(),
);

final _wordCategoriesSessions = _ReferenceSessions(
  WordCategoriesDeck.gameId,
  WordCategoriesSession.decode,
  const WordCategoriesConflict(),
);

final _verbalAnalogySessions = _ReferenceSessions(
  VerbalAnalogyDeck.gameId,
  VerbalAnalogySession.decode,
  const VerbalAnalogyConflict(),
);

final _contextCluesSessions = _ReferenceSessions(
  ContextCluesDeck.gameId,
  ContextCluesSession.decode,
  const ContextCluesConflict(),
);

final _wordGridSessions = _ReferenceSessions(
  WordGridDeck.gameId,
  WordGridSession.decode,
  const WordGridConflict(),
);

final _wordGuessSessions = _ReferenceSessions(
  WordGuessDeck.gameId,
  WordGuessSession.decode,
  const WordGuessConflict(),
);

final _fourGroupsSessions = _ReferenceSessions(
  FourGroupsDeck.gameId,
  FourGroupsSession.decode,
  const FourGroupsConflict(),
);

final _brevitySessions = _ReferenceSessions(
  BrevityDeck.gameId,
  BrevitySession.decode,
  const BrevityConflict(),
);

final _wordLadderSessions = _ReferenceSessions(
  WordLadderDeck.gameId,
  WordLadderSession.decode,
  const WordLadderConflict(),
);

final _letterHiveSessions = _ReferenceSessions(
  LetterHiveDeck.gameId,
  LetterHiveSession.decode,
  const LetterHiveConflict(),
);

final _miniCrosswordSessions = _ReferenceSessions(
  MiniCrosswordDeck.gameId,
  MiniCrosswordSession.decode,
  const MiniCrosswordConflict(),
);

final _themeSearchSessions = _ReferenceSessions(
  ThemeSearchDeck.gameId,
  ThemeSearchSession.decode,
  const ThemeSearchConflict(),
);

final _nonogramSessions = _ReferenceSessions(
  NonogramDeck.gameId,
  NonogramSession.decode,
  const NonogramConflict(),
);

final _logicMinesSessions = _ReferenceSessions(
  LogicMinesDeck.gameId,
  LogicMinesSession.decode,
  const LogicMinesConflict(),
);

final _takuzuSessions = _ReferenceSessions(
  TakuzuDeck.gameId,
  TakuzuSession.decode,
  const TakuzuConflict(),
);

final _futoshikiSessions = _ReferenceSessions(
  FutoshikiDeck.gameId,
  FutoshikiSession.decode,
  const FutoshikiConflict(),
);

final _skyscrapersSessions = _ReferenceSessions(
  SkyscrapersDeck.gameId,
  SkyscrapersSession.decode,
  const SkyscrapersConflict(),
);

final _akariSessions = _ReferenceSessions(
  AkariDeck.gameId,
  AkariSession.decode,
  const AkariConflict(),
);

final _kenKenSessions = _ReferenceSessions(
  KenKenDeck.gameId,
  KenKenSession.decode,
  const KenKenConflict(),
);

final _starBattleSessions = _ReferenceSessions(
  StarBattleDeck.gameId,
  StarBattleSession.decode,
  const StarBattleConflict(),
);

final _mateInOneSessions = _ReferenceSessions(
  MateInOneDeck.gameId,
  MateInOneSession.decode,
  const MateInOneConflict(),
);

final _lightsOutSessions = _ReferenceSessions(
  LightsOutDeck.gameId,
  LightsOutSession.decode,
  const LightsOutConflict(),
);

final _tileMergeSessions = _ReferenceSessions(
  TileMergeDeck.gameId,
  TileMergeSession.decode,
  const TileMergeConflict(),
);

final _dotEstimateSessions = _ReferenceSessions(
  DotEstimateDeck.gameId,
  DotEstimateSession.decode,
  const DotEstimateConflict(),
);

final _moreOrLessSessions = _ReferenceSessions(
  MoreOrLessDeck.gameId,
  MoreOrLessSession.decode,
  const MoreOrLessConflict(),
);

final _makeTargetSessions = _ReferenceSessions(
  MakeTargetDeck.gameId,
  MakeTargetSession.decode,
  const MakeTargetConflict(),
);

final _pinballRecallSessions = _ReferenceSessions(
  PinballRecallDeck.gameId,
  PinballRecallSession.decode,
  const PinballRecallConflict(),
);

final _riverWatchSessions = _ReferenceSessions(
  RiverWatchDeck.gameId,
  RiverWatchSession.decode,
  const RiverWatchConflict(),
);

final _spatialMatchSessions = _ReferenceSessions(
  SpatialMatchDeck.gameId,
  SpatialMatchSession.decode,
  const SpatialMatchConflict(),
);

final _noRepeatSessions = _ReferenceSessions(
  NoRepeatDeck.gameId,
  NoRepeatSession.decode,
  const NoRepeatConflict(),
);

final _drumBeatSessions = _ReferenceSessions(
  DrumBeatDeck.gameId,
  DrumBeatSession.decode,
  const DrumBeatConflict(),
);

final _towerStackSessions = _ReferenceSessions(
  TowerStackDeck.gameId,
  TowerStackSession.decode,
  const TowerStackConflict(),
);

final _numberLinkSessions = _ReferenceSessions(
  NumberLinkDeck.gameId,
  NumberLinkSession.decode,
  const NumberLinkConflict(),
);

final _flightPathSessions = _ReferenceSessions(
  FlightPathDeck.gameId,
  FlightPathSession.decode,
  const FlightPathConflict(),
);

final _symbolRecalls = _ReferenceSessions(
  SymbolRecallDeck.gameId,
  SymbolRecallSession.decode,
  const SymbolRecallConflict(),
);

final _reverseSequences = _ReferenceSessions(
  ReverseSequenceDeck.gameId,
  ReverseSequenceSession.decode,
  const ReverseSequenceConflict(),
);

final _flashMemories = _ReferenceSessions(
  FlashMemoryDeck.gameId,
  FlashMemorySession.decode,
  const FlashMemoryConflict(),
);

final _hiddenObjects = _ReferenceSessions(
  HiddenObjectsDeck.gameId,
  HiddenObjectsSession.decode,
  const HiddenObjectsConflict(),
);

final _memoryPaths = _ReferenceSessions(
  MemoryPathDeck.gameId,
  MemoryPathSession.decode,
  const MemoryPathConflict(),
);

final _soundMemories = _ReferenceSessions(
  SoundMemoryDeck.gameId,
  SoundMemorySession.decode,
  const SoundMemoryConflict(),
);

final _faceNames = _ReferenceSessions(
  FaceNameDeck.gameId,
  FaceNameSession.decode,
  const FaceNameConflict(),
);

final _colorRecall = _ReferenceSessions(
  ColorRecallDeck.gameId,
  ColorRecallSession.decode,
  const ColorRecallConflict(),
);

final _numberRecall = _ReferenceSessions(
  NumberRecallDeck.gameId,
  NumberRecallSession.decode,
  const NumberRecallConflict(),
);

final _objectRecall = _ReferenceSessions(
  ObjectRecallDeck.gameId,
  ObjectRecallSession.decode,
  const ObjectRecallConflict(),
);

final _anagrams = _ReferenceSessions(
  AnagramDeck.gameId,
  AnagramSession.decode,
  const AnagramConflict(),
);

final _taskSwitches = _ReferenceSessions(
  SwitchingDeck.gameId,
  TaskSwitchingSession.decode,
  const TaskSwitchingConflict(),
);

final _shapeSequences = _ReferenceSessions(
  ShapeSequenceDeck.gameId,
  ShapeSequenceSession.decode,
  const ShapeSequenceConflict(),
);

final _hanoiSessions = _ReferenceSessions(
  HanoiPuzzle.gameId,
  HanoiSession.decode,
  const HanoiConflict(),
);

final _quickMatches = _ReferenceSessions(
  QuickMatchDeck.gameId,
  QuickMatchSession.decode,
  const QuickMatchConflict(),
);

final _cubeCountingSessions = _ReferenceSessions(
  CubeCountingDeck.gameId,
  CubeCountingSession.decode,
  const CubeCountingConflict(),
);

final _multiplications = _ReferenceSessions(
  MultiplicationDeck.gameId,
  MultiplicationSession.decode,
  const MultiplicationConflict(),
);

final _subtractions = _ReferenceSessions(
  SubtractionDeck.gameId,
  SubtractionSession.decode,
  const SubtractionConflict(),
);

final _visualSearches = _ReferenceSessions(
  VisualSearchDeck.gameId,
  VisualSearchSession.decode,
  const VisualSearchConflict(),
);

final _focusTargets = _ReferenceSessions(
  FocusTargetDeck.gameId,
  FocusTargetSession.decode,
  const FocusTargetConflict(),
);

final _sudokuSessions = _ReferenceSessions(
  SudokuPuzzle.gameId,
  SudokuSession.decode,
  const SudokuSessionConflict(),
);

final _oddOneOuts = _ReferenceSessions(
  OddOneOutDeck.gameId,
  OddOneOutSession.decode,
  const OddOneOutConflict(),
);

final _numberSequences = _ReferenceSessions(
  NumberSequenceDeck.gameId,
  NumberSequenceSession.decode,
  const NumberSequenceConflict(),
);

final _cardMatches = _ReferenceSessions(
  CardMatchDeck.gameId,
  CardMatchSession.decode,
  const CardMatchConflict(),
);

final _sequenceSessions = _ReferenceSessions(
  SequenceDeck.gameId,
  SequenceSession.decode,
  const SequenceSessionConflict(),
);

final _patternSessions = _ReferenceSessions(
  PatternPuzzle.gameId,
  PatternSession.decode,
  const PatternSessionConflict(),
);

final _dualSessions = _ReferenceSessions(
  DualRun.gameId,
  DualSession.decode,
  const DualSessionConflict(),
);

bool _shouldAdvanceLogic(LogicSession current, LogicSession incoming) {
  if (current.seed != incoming.seed || current.tier != incoming.tier) {
    throw const BackupConflict();
  }
  if (current.sameAssignments(incoming) &&
      current.checked == incoming.checked) {
    final incomingTime = incoming.activeMs;
    return current.revision == incoming.revision &&
        current.completedMs == incoming.completedMs &&
        incomingTime != null &&
        incomingTime > (current.activeMs ?? -1);
  }
  if (incoming.revision == 0) {
    return false;
  }
  if (current.revision != 0) throw const BackupConflict();
  return true;
}

bool _shouldAdvanceOrdered<T extends OrderedReferenceSession<T>>(
  T current,
  T incoming,
) {
  if (incoming.isPrefixOf(current)) {
    if ((current, incoming) case (
      MeasuredReferenceSession local,
      MeasuredReferenceSession remote,
    )) {
      return local.revision == remote.revision &&
          local.completedMs == remote.completedMs &&
          (remote.activeMs ?? -1) > (local.activeMs ?? -1);
    }
    return false;
  }
  if (current.isPrefixOf(incoming)) return true;
  throw const BackupConflict();
}
