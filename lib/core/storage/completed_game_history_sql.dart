part of 'memory_sql_store.dart';

mixin _CompletedGameHistoryStore
    implements
        GameHistoryStore,
        DailyChallengeStore,
        EntitlementCache,
        PuzzleLevelStore {
  static const _referenceActiveMs =
      '''
    CASE WHEN game IN ('${AdditionDeck.gameId}', '${LogicPuzzle.gameId}',
                       '${ColorConflictDeck.gameId}', '${RotationPuzzle.gameId}',
                       '${ReactionPlan.gameId}', '${WordBoard.gameId}',
                       '${WaterPuzzle.gameId}', '${PatternPuzzle.gameId}', '${DualRun.gameId}',
                       '${SequenceDeck.gameId}', '${CardMatchDeck.gameId}', '${NumberSequenceDeck.gameId}',
                       '${OddOneOutDeck.gameId}', '${SudokuPuzzle.gameId}', '${FocusTargetDeck.gameId}',
                       '${VisualSearchDeck.gameId}', '${SubtractionDeck.gameId}', '${MultiplicationDeck.gameId}',
                       '${CubeCountingDeck.gameId}', '${QuickMatchDeck.gameId}', '${HanoiPuzzle.gameId}',
                       '${ShapeSequenceDeck.gameId}', '${SwitchingDeck.gameId}', '${AnagramDeck.gameId}',
                       '${ObjectRecallDeck.gameId}', '${NumberRecallDeck.gameId}', '${ColorRecallDeck.gameId}',
                       '${FaceNameDeck.gameId}', '${SoundMemoryDeck.gameId}', '${MemoryPathDeck.gameId}',
                       '${HiddenObjectsDeck.gameId}', '${FlashMemoryDeck.gameId}', '${ReverseSequenceDeck.gameId}',
                       '${SymbolRecallDeck.gameId}', '${StoryRecallDeck.gameId}', '${WordRecallDeck.gameId}', '${DualMemoryDeck.gameId}', '${VisualSnapshotDeck.gameId}', '${LocationRecallDeck.gameId}', '${MemoryMatrixDeck.gameId}', '${NBackDeck.gameId}', '${SymbolSequenceDeck.gameId}', '${TruthLiesDeck.gameId}', '${ConstraintPuzzleDeck.gameId}', '${CodeBreakerDeck.gameId}', '${BalanceLogicDeck.gameId}', '${OrderPuzzleDeck.gameId}', '${DeductionCardsDeck.gameId}', '${BooleanChallengeDeck.gameId}', '${LogicGatesDeck.gameId}', '${SetTheoryDeck.gameId}', '${ShapeDeductionDeck.gameId}', '${RiverCrossingDeck.gameId}', '${KnightsTourDeck.gameId}', '${DominoLogicDeck.gameId}', '${RuleDiscoveryDeck.gameId}', '${DetectiveLogicDeck.gameId}', '${MovingTargetDeck.gameId}', '${DifferenceHuntDeck.gameId}', '${SymbolScannerDeck.gameId}', '${FocusShiftDeck.gameId}', '${TargetCountingDeck.gameId}', '${IgnoreNoiseDeck.gameId}', '${SelectiveAttentionDeck.gameId}', '${SignalWatchDeck.gameId}', '${TrailConnectDeck.gameId}', '${PeripheralFocusDeck.gameId}', '${VisualFilterDeck.gameId}', '${AttentionSwitchDeck.gameId}', '${DivisionMasterDeck.gameId}', '${NumberBalanceDeck.gameId}', '${EquationBuilderDeck.gameId}', '${MissingNumberDeck.gameId}', '${MathSprintDeck.gameId}', '${FractionMatchDeck.gameId}', '${PercentageChallengeDeck.gameId}', '${EstimationDeck.gameId}', '${NumberTowerDeck.gameId}', '${MentalArithmeticDeck.gameId}', '${NumberSortingDeck.gameId}', '${TargetNumberDeck.gameId}', '${PrimeHunterDeck.gameId}', '${MathMatrixDeck.gameId}', '${RatioPuzzleDeck.gameId}', '${ArithmeticPathDeck.gameId}', '${FinancialMathDeck.gameId}', '${MirrorImageDeck.gameId}', '${PaperFoldingDeck.gameId}', '${TangramDeck.gameId}', '${ShapeAssemblyDeck.gameId}', '${PerspectiveMatchDeck.gameId}', '${ThreeDRotationDeck.gameId}', '${ShadowMatchDeck.gameId}', '${BlockConstructionDeck.gameId}', '${MazeNavigationDeck.gameId}', '${ObjectOrientationDeck.gameId}', '${SpatialGridDeck.gameId}', '${ShapeTransformationDeck.gameId}', '${IsometricBuilderDeck.gameId}', '${ColorRushDeck.gameId}', '${RapidSortingDeck.gameId}', '${SymbolSprintDeck.gameId}', '${FlashCompareDeck.gameId}', '${SpeedDecisionDeck.gameId}', '${NumberRushDeck.gameId}', '${DirectionRushDeck.gameId}', '${ReflexSwitchDeck.gameId}', '${ColorPatternDeck.gameId}', '${RhythmPatternDeck.gameId}', '${SymmetryDeck.gameId}', '${PatternCompletionDeck.gameId}', '${MosaicMatchDeck.gameId}', '${FractalPatternDeck.gameId}', '${TilePatternDeck.gameId}', '${VisualAnalogyDeck.gameId}', '${GridTransformationDeck.gameId}', '${HiddenRuleDeck.gameId}', '${PatternSortingDeck.gameId}', '${SequenceEvolutionDeck.gameId}', '${MultiAttributeDeck.gameId}', '${PipeConnectDeck.gameId}', '${FlowNetworkDeck.gameId}', '${SokobanDeck.gameId}', '${UnblockDeck.gameId}', '${ResourcePlannerDeck.gameId}', '${RouteOptimizerDeck.gameId}', '${BridgeBuilderDeck.gameId}', '${CircuitPuzzleDeck.gameId}', '${SlidingPuzzleDeck.gameId}', '${TrafficControlDeck.gameId}', '${GearPuzzleDeck.gameId}', '${ChainReactionDeck.gameId}', '${LimitedMovesDeck.gameId}', '${SplitAttentionDeck.gameId}', '${AirTrafficDeck.gameId}', '${TrainDispatcherDeck.gameId}', '${KitchenManagerDeck.gameId}', '${DualArithmeticDeck.gameId}', '${SignalManagerDeck.gameId}', '${MemoryReactionDeck.gameId}', '${ControlCenterDeck.gameId}', '${SynonymMatchDeck.gameId}', '${AntonymMatchDeck.gameId}', '${WordAssociationDeck.gameId}', '${SentenceOrderDeck.gameId}', '${MissingWordDeck.gameId}', '${ReadingSprintDeck.gameId}', '${ReadingComprehensionDeck.gameId}', '${VocabularyRecallDeck.gameId}', '${SpellingChallengeDeck.gameId}', '${GrammarFixDeck.gameId}', '${WordCategoriesDeck.gameId}', '${VerbalAnalogyDeck.gameId}', '${ContextCluesDeck.gameId}', '${WordGridDeck.gameId}', '${WordGuessDeck.gameId}', '${FourGroupsDeck.gameId}', '${BrevityDeck.gameId}', '${WordLadderDeck.gameId}', '${LetterHiveDeck.gameId}', '${MiniCrosswordDeck.gameId}', '${ThemeSearchDeck.gameId}', '${NonogramDeck.gameId}', '${LogicMinesDeck.gameId}', '${TakuzuDeck.gameId}', '${FutoshikiDeck.gameId}', '${SkyscrapersDeck.gameId}', '${AkariDeck.gameId}', '${KenKenDeck.gameId}', '${StarBattleDeck.gameId}', '${MateInOneDeck.gameId}', '${LightsOutDeck.gameId}', '${TileMergeDeck.gameId}', '${DotEstimateDeck.gameId}', '${MoreOrLessDeck.gameId}', '${MakeTargetDeck.gameId}', '${PinballRecallDeck.gameId}', '${RiverWatchDeck.gameId}', '${SpatialMatchDeck.gameId}', '${NoRepeatDeck.gameId}', '${DrumBeatDeck.gameId}', '${TowerStackDeck.gameId}', '${NumberLinkDeck.gameId}', '${FlightPathDeck.gameId}')
      AND json_type(snapshot, '\$.activeMs') = 'integer'
      AND json_extract(snapshot, '\$.activeMs') BETWEEN 0 AND ${ActiveTrainingClock.maxMilliseconds}
    THEN json_extract(snapshot, '\$.activeMs') END
  ''';

  Future<_SessionDatabase> _connect();
  Future<T> _transaction<T>(Future<T> Function(_SessionDatabase) action);

  @override
  Future<Map<String, Object?>?> loadModeRun(GameMode mode) async {
    final db = await _connect();
    final row = await db
        .customSelect(
          'SELECT state FROM mode_runs WHERE mode = ?',
          variables: [Variable<String>(mode.name)],
        )
        .getSingleOrNull();
    if (row == null) return null;
    final value = jsonDecode(row.read<String>('state'));
    return value is Map<String, Object?> ? value : null;
  }

  @override
  Future<void> saveModeRun(GameMode mode, Map<String, Object?> state) =>
      _transaction((db) async {
        await db.customStatement(
          '''
          INSERT INTO mode_runs (mode, state, updated_ms) VALUES (?, ?, ?)
          ON CONFLICT (mode) DO UPDATE SET
            state = excluded.state, updated_ms = excluded.updated_ms
          ''',
          [mode.name, jsonEncode(state), DateTime.now().millisecondsSinceEpoch],
        );
      });

  /// Favourite game ids, kept in `app_state`.
  Future<Set<String>> loadFavourites() async {
    final db = await _connect();
    final row = await db
        .customSelect("SELECT value FROM app_state WHERE key = 'favourites'")
        .getSingleOrNull();
    final value = row == null ? null : jsonDecode(row.read<String>('value'));
    return value is List
        ? {
            for (final v in value)
              if (v is String) v,
          }
        : {};
  }

  Future<void> saveFavourites(Set<String> ids) => _transaction((db) async {
    await db.customStatement(
      '''
      INSERT INTO app_state (key, value) VALUES ('favourites', ?)
      ON CONFLICT (key) DO UPDATE SET value = excluded.value
      ''',
      [jsonEncode((ids.toList()..sort()).take(60).toList())],
    );
  });

  /// Numbered puzzle levels (1 to 999) finished for one game, in `app_state`.
  @override
  Future<Set<int>> loadPuzzleLevels(String game) async =>
      PuzzleLevelProgressCodec.decode(await loadAppText('levels.$game'));

  @override
  Future<void> completePuzzleLevel(String game, int level, {int stars = 0}) =>
      _transaction((db) async {
        final done = await loadPuzzleLevels(game);
        done.add(level);
        final best = await loadLevelStars(game);
        if (stars > (best[level] ?? 0)) best[level] = stars.clamp(0, 3);
        for (final (key, value) in [
          ('text.levels.$game', PuzzleLevelProgressCodec.encode(done)),
          ('text.levelstars.$game', LevelStarsCodec.encode(best)),
        ]) {
          await db.customStatement(
            '''
            INSERT INTO app_state (key, value) VALUES (?, ?)
            ON CONFLICT (key) DO UPDATE SET value = excluded.value
            ''',
            [key, jsonEncode(value)],
          );
        }
      });

  @override
  Future<Map<int, int>> loadLevelStars(String game) async =>
      LevelStarsCodec.decode(await loadAppText('levelstars.$game'));

  /// A short text preference kept in `app_state`, e.g. the effects level.
  Future<String?> loadAppText(String key) async {
    final db = await _connect();
    final row = await db
        .customSelect(
          'SELECT value FROM app_state WHERE key = ?',
          variables: [Variable<String>('text.$key')],
        )
        .getSingleOrNull();
    final value = row == null ? null : jsonDecode(row.read<String>('value'));
    return value is String ? value : null;
  }

  Future<void> saveAppText(String key, String value) =>
      _transaction((db) async {
        await db.customStatement(
          '''
          INSERT INTO app_state (key, value) VALUES (?, ?)
          ON CONFLICT (key) DO UPDATE SET value = excluded.value
          ''',
          ['text.$key', jsonEncode(value)],
        );
      });

  /// A small yes/no preference kept in `app_state`, e.g. haptics.
  Future<bool?> loadAppFlag(String key) async {
    final db = await _connect();
    final row = await db
        .customSelect(
          'SELECT value FROM app_state WHERE key = ?',
          variables: [Variable<String>('flag.$key')],
        )
        .getSingleOrNull();
    final value = row == null ? null : jsonDecode(row.read<String>('value'));
    return value is bool ? value : null;
  }

  Future<void> saveAppFlag(String key, bool value) => _transaction((db) async {
    await db.customStatement(
      '''
      INSERT INTO app_state (key, value) VALUES (?, ?)
      ON CONFLICT (key) DO UPDATE SET value = excluded.value
      ''',
      ['flag.$key', jsonEncode(value)],
    );
  });

  @override
  Future<PremiumEntitlement?> loadEntitlement() async {
    final db = await _connect();
    final row = await db
        .customSelect("SELECT value FROM app_state WHERE key = 'premium'")
        .getSingleOrNull();
    if (row == null) return null;
    final value = jsonDecode(row.read<String>('value'));
    return PremiumEntitlement.fromJson(
      value is Map<String, Object?> ? value : null,
    );
  }

  @override
  Future<void> saveEntitlement(PremiumEntitlement? entitlement) =>
      _transaction((db) async {
        if (entitlement == null) {
          await db.customUpdate(
            "DELETE FROM app_state WHERE key = 'premium'",
            updateKind: UpdateKind.delete,
          );
        } else {
          await db.customStatement(
            '''
            INSERT INTO app_state (key, value) VALUES ('premium', ?)
            ON CONFLICT (key) DO UPDATE SET value = excluded.value
            ''',
            [jsonEncode(entitlement.toJson())],
          );
        }
      });

  @override
  Future<void> clearModeRun(GameMode mode) => _transaction((db) async {
    await db.customUpdate(
      'DELETE FROM mode_runs WHERE mode = ?',
      variables: [Variable<String>(mode.name)],
      updateKind: UpdateKind.delete,
    );
  });

  @override
  Future<int?> unfinishedSeed(GameDefinition game) async {
    final db = await _connect();
    final row = await db
        .customSelect(
          game == GameDefinition.memory
              ? 'SELECT seed FROM memory_sessions WHERE completed_ms IS NULL'
              : '''
      SELECT json_extract(snapshot, '\$.seed') AS seed FROM reference_sessions
      WHERE game = ? AND completed_ms IS NULL
      ''',
          variables: [
            if (game != GameDefinition.memory) Variable<String>(game.id),
          ],
        )
        .getSingleOrNull();
    return row?.read<int?>('seed');
  }

  @override
  Future<void> discardUnfinished(GameDefinition game) => _transaction((
    db,
  ) async {
    await db.customUpdate(
      game == GameDefinition.memory
          ? 'DELETE FROM memory_sessions WHERE completed_ms IS NULL'
          : 'DELETE FROM reference_sessions '
                'WHERE game = ? AND completed_ms IS NULL',
      variables: [if (game != GameDefinition.memory) Variable<String>(game.id)],
      updateKind: UpdateKind.delete,
    );
  });

  @override
  Future<List<HistoryEntry>> seededResultsSince(
    GameDefinition game,
    int seed,
    DateTime since,
  ) async {
    final rows = await _seededRows(
      game,
      seed,
      extra: 'AND completed_ms >= ? ORDER BY completed_ms, sequence',
      extraVariables: [Variable<int>(since.millisecondsSinceEpoch)],
    );
    return List.unmodifiable(rows.map(_historyEntry));
  }

  /// Completed sessions of [game] with [seed], from whichever table holds
  /// the game, in the history row shape.
  Future<List<QueryRow>> _seededRows(
    GameDefinition game,
    int seed, {
    String extra = '',
    List<Variable> extraVariables = const [],
  }) async {
    final db = await _connect();
    final memory = game == GameDefinition.memory;
    return db
        .customSelect(
          memory
              ? '''
      SELECT 0 AS source, sequence, 'MEM01' AS game, id, completed_ms,
        seed, generator_version, score_version, tier, self_paced, rounds,
        round_count, NULL AS snapshot, 0 AS revision, active_ms
      FROM memory_sessions
      WHERE completed_ms IS NOT NULL AND seed = ? $extra
      '''
              : '''
      SELECT 1 AS source, sequence, game, id, completed_ms, snapshot, revision,
        $_referenceActiveMs AS active_ms
      FROM reference_sessions
      WHERE completed_ms IS NOT NULL AND game = ?
        AND json_extract(snapshot, '\$.seed') = ? $extra
      ''',
          variables: [
            if (!memory) Variable<String>(game.id),
            Variable<int>(seed),
            ...extraVariables,
          ],
        )
        .get();
  }

  @override
  Future<HistoryEntry?> bestChallengeResult(
    GameDefinition game,
    int seed,
  ) async {
    HistoryEntry? best;
    for (final entry in (await _seededRows(game, seed)).map(_historyEntry)) {
      if (best == null ||
          entry.score * best.maximum > best.score * entry.maximum) {
        best = entry;
      }
    }
    return best;
  }

  @override
  Future<HistoryPage> completedHistory({
    GameDefinition? game,
    HistoryCursor? after,
    int limit = 20,
  }) async => _completedHistory(await _connect(), game, after, limit);

  @override
  Future<List<HistoryActivityDay>> historyActivity(
    HistoryWindow window, {
    required DateTime asOf,
  }) async {
    final local = asOf.toLocal();
    final days = List.generate(
      window.days,
      (index) => DateTime(local.year, local.month, local.day - index),
    );
    final through = asOf.millisecondsSinceEpoch + 1;
    final bounds = List.generate(days.length, (index) => '($index, ?, ?)');
    final db = await _connect();
    final rows = await db
        .customSelect(
          '''
      WITH day_bounds(day_index, start_ms, end_ms) AS (
        VALUES ${bounds.join(', ')}
      ), memory_by_day AS (
        SELECT day_index, count(completed_ms) AS completions,
          count(active_ms) AS measured_sessions, sum(active_ms) AS active_ms
        FROM day_bounds
        LEFT JOIN memory_sessions ON completed_ms >= start_ms AND completed_ms < end_ms
        GROUP BY day_index
      ), reference_rows AS (
        SELECT day_index, completed_ms, $_referenceActiveMs AS active_ms
        FROM day_bounds
        LEFT JOIN reference_sessions ON completed_ms >= start_ms AND completed_ms < end_ms
      ), reference_by_day AS (
        SELECT day_index, count(completed_ms) AS completions,
          count(active_ms) AS measured_sessions, sum(active_ms) AS active_ms
        FROM reference_rows GROUP BY day_index
      )
      SELECT
        m.completions + r.completions AS completions,
        m.measured_sessions + r.measured_sessions AS measured_sessions,
        CASE WHEN m.active_ms IS NOT NULL OR r.active_ms IS NOT NULL
          THEN coalesce(m.active_ms, 0) + coalesce(r.active_ms, 0) END AS active_ms
      FROM memory_by_day m JOIN reference_by_day r USING (day_index)
      ORDER BY day_index
      ''',
          variables: [
            for (var index = 0; index < days.length; index++) ...[
              Variable<int>(days[index].millisecondsSinceEpoch),
              Variable<int>(
                index == 0 ? through : days[index - 1].millisecondsSinceEpoch,
              ),
            ],
          ],
        )
        .get();
    return List.unmodifiable([
      for (var index = 0; index < days.length; index++)
        (
          date: days[index],
          completions: rows[index].read<int>('completions'),
          measuredSessions: rows[index].read<int>('measured_sessions'),
          activeMs: rows[index].readNullable<int>('active_ms'),
        ),
    ]);
  }

  @override
  Future<List<HistoryEntry>> historyForExport({GameDefinition? game}) async {
    final part = await historyExportPart(game: game);
    if (part.next != null) throw const HistoryExportTooLarge();
    return part.entries;
  }

  @override
  Future<HistoryExportPart> historyExportPart({
    GameDefinition? game,
    HistoryExportCursor? after,
  }) => _transaction((db) async {
    final revision =
        (await db
                .customSelect(
                  'SELECT revision FROM history_export_revision WHERE id = 1',
                )
                .getSingle())
            .read<int>('revision');
    if (after != null && (after.revision != revision || after.game != game)) {
      throw const HistoryExportChanged();
    }
    final entries = <HistoryEntry>[];
    var position = after?.position;
    do {
      final page = await _completedHistory(db, game, position, 100);
      entries.addAll(page.entries);
      position = page.next;
    } while (position != null && entries.length < ProgressBackup.maxSessions);
    return (
      entries: List<HistoryEntry>.unmodifiable(entries),
      next: position == null
          ? null
          : (position: position, revision: revision, game: game),
    );
  });

  Future<HistoryPage> _completedHistory(
    _SessionDatabase db,
    GameDefinition? game,
    HistoryCursor? after,
    int limit,
  ) async {
    RangeError.checkValueInInterval(limit, 1, 100, 'limit');
    const memoryProjection = '''
      SELECT 0 AS source, sequence, 'MEM01' AS game, id, completed_ms,
        seed, generator_version, score_version, tier, self_paced, rounds,
        round_count, NULL AS snapshot, 0 AS revision, active_ms
      FROM memory_sessions WHERE completed_ms IS NOT NULL
    ''';
    const referenceProjection =
        '''
      SELECT 1 AS source, sequence, game, id, completed_ms,
        NULL, NULL, NULL, NULL, NULL, NULL, NULL, snapshot, revision,
        $_referenceActiveMs AS active_ms
      FROM reference_sessions WHERE completed_ms IS NOT NULL
    ''';
    final sources = [
      if (game == null || game == GameDefinition.memory)
        _historySource(memoryProjection, 0, after, limit),
      if (game != GameDefinition.memory)
        _historySource(referenceProjection, 1, after, limit, game: game),
    ];
    final query = sources.map((source) => source.sql).join(' UNION ALL ');
    final rows = await db
        .customSelect(
          '''
      $query
      ORDER BY completed_ms DESC, source DESC, sequence DESC
      LIMIT ?
      ''',
          variables: [
            for (final source in sources) ...source.variables,
            Variable<int>(limit + 1),
          ],
        )
        .get();
    final visible = rows.take(limit);
    return (
      entries: List<HistoryEntry>.unmodifiable(visible.map(_historyEntry)),
      next: rows.length <= limit ? null : _cursor(visible.last),
    );
  }

  static ({String sql, List<Variable> variables}) _historySource(
    String projection,
    int source,
    HistoryCursor? after,
    int limit, {
    GameDefinition? game,
  }) {
    final gameFilter = game == null ? '' : 'AND game = ?';
    final cursorFilter = after == null
        ? ''
        : switch (source.compareTo(after.source)) {
            -1 => 'AND completed_ms <= ?',
            0 => 'AND (completed_ms, sequence) < (?, ?)',
            _ => 'AND completed_ms < ?',
          };
    return (
      sql:
          '''
        SELECT * FROM (
          $projection $gameFilter $cursorFilter
          ORDER BY completed_ms DESC, sequence DESC LIMIT ?
        )
        ''',
      variables: [
        if (game != null) Variable<String>(game.id),
        if (after != null) ...[
          Variable<int>(after.completedMs),
          if (after.source == source) Variable<int>(after.sequence),
        ],
        Variable<int>(limit + 1),
      ],
    );
  }

  static HistoryCursor _cursor(QueryRow row) => (
    completedMs: row.read<int>('completed_ms'),
    source: row.read<int>('source'),
    sequence: row.read<int>('sequence'),
  );

  static HistoryEntry _historyEntry(QueryRow row) {
    final code = row.read<String>('game');
    final game = GameDefinition.byId[code];
    if (game == null) throw const FormatException('Unknown game in history.');
    final ms = row.read<int>('completed_ms');
    if (ms < 0 || ms > 253402300799999) {
      throw const FormatException('Invalid game completion time.');
    }
    final memory = game == GameDefinition.memory;
    final result = switch (game) {
      GameDefinition.memory => _memoryResult(row),
      GameDefinition.logic => _logicResult(_logicSessions._decodeRow(row)),
      GameDefinition.color => _colorResult(_colorSessions._decodeRow(row)),
      GameDefinition.addition => (
        score: _additionSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.rotation => (
        score: _rotationSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.reaction => (
        score: _reactionSessions._decodeRow(row).replay().points,
        timed: true,
      ),
      GameDefinition.words => (
        score: _wordSessions._decodeRow(row).points,
        timed: false,
      ),
      GameDefinition.water => (
        score: _waterSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.matrix => (
        score: _patternSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.dual => _dualResult(_dualSessions._decodeRow(row)),
      GameDefinition.taskSwitching => (
        score: _taskSwitches._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.anagram => (
        score: _anagrams._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.objectRecall => (
        score: _objectRecall._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.numberRecall => (
        score: _numberRecall._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.colorRecall => (
        score: _colorRecall._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.faceName => (
        score: _faceNames._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.soundMemory => (
        score: _soundMemories._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.memoryPath => (
        score: _memoryPaths._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.hiddenObjects => (
        score: _hiddenObjects._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.flashMemory => (
        score: _flashMemories._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.reverseSequence => (
        score: _reverseSequences._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.symbolRecall => (
        score: _symbolRecalls._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.storyRecall => (
        score: _storyRecalls._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.wordRecall => (
        score: _wordRecalls._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.dualMemory => (
        score: _dualMemorySessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.visualSnapshot => (
        score: _visualSnapshots._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.locationRecall => (
        score: _locationRecalls._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.memoryMatrix => (
        score: _memoryMatrices._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.nBack => (
        score: _nBackSessions._decodeRow(row).replay().points,
        timed: true,
      ),
      GameDefinition.symbolSequence => (
        score: _symbolSequenceSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.truthLies => (
        score: _truthLiesSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.constraintPuzzle => (
        score: _constraintPuzzleSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.codeBreaker => (
        score: _codeBreakerSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.balanceLogic => (
        score: _balanceLogicSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.orderPuzzle => (
        score: _orderPuzzleSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.deductionCards => (
        score: _deductionCardsSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.booleanChallenge => (
        score: _booleanChallengeSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.logicGates => (
        score: _logicGatesSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.setTheory => (
        score: _setTheorySessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.shapeDeduction => (
        score: _shapeDeductionSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.riverCrossing => (
        score: _riverCrossingSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.knightsTour => (
        score: _knightsTourSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.dominoLogic => (
        score: _dominoLogicSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.ruleDiscovery => (
        score: _ruleDiscoverySessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.detectiveLogic => (
        score: _detectiveLogicSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.movingTarget => (
        score: _movingTargetSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.differenceHunt => (
        score: _differenceHuntSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.symbolScanner => _scannerResult(
        _symbolScannerSessions._decodeRow(row),
      ),
      GameDefinition.focusShift => (
        score: _focusShiftSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.targetCounting => _targetCountingResult(
        _targetCountingSessions._decodeRow(row),
      ),
      GameDefinition.ignoreNoise => _ignoreNoiseResult(
        _ignoreNoiseSessions._decodeRow(row),
      ),
      GameDefinition.selectiveAttention => _selectiveAttentionResult(
        _selectiveAttentionSessions._decodeRow(row),
      ),
      GameDefinition.signalWatch => _signalWatchResult(
        _signalWatchSessions._decodeRow(row),
      ),
      GameDefinition.trailConnect => (
        score: _trailConnectSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.peripheralFocus => _peripheralFocusResult(
        _peripheralFocusSessions._decodeRow(row),
      ),
      GameDefinition.visualFilter => (
        score: _visualFilterSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.attentionSwitch => _attentionSwitchResult(
        _attentionSwitchSessions._decodeRow(row),
      ),
      GameDefinition.divisionMaster => (
        score: _divisionMasterSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.numberBalance => (
        score: _numberBalanceSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.equationBuilder => (
        score: _equationBuilderSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.missingNumber => (
        score: _missingNumberSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.mathSprint => _mathSprintResult(
        _mathSprintSessions._decodeRow(row),
      ),
      GameDefinition.fractionMatch => (
        score: _fractionMatchSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.percentageChallenge => (
        score: _percentageChallengeSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.estimation => (
        score: _estimationSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.numberTower => (
        score: _numberTowerSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.mentalArithmetic => (
        score: _mentalArithmeticSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.numberSorting => (
        score: _numberSortingSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.targetNumber => (
        score: _targetNumberSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.primeHunter => (
        score: _primeHunterSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.mathMatrix => (
        score: _mathMatrixSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.ratioPuzzle => (
        score: _ratioPuzzleSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.arithmeticPath => (
        score: _arithmeticPathSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.financialMath => (
        score: _financialMathSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.mirrorImage => (
        score: _mirrorImageSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.paperFolding => (
        score: _paperFoldingSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.tangram => (
        score: _tangramSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.shapeAssembly => (
        score: _shapeAssemblySessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.perspectiveMatch => (
        score: _perspectiveMatchSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.threeDRotation => (
        score: _threeDRotationSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.shadowMatch => (
        score: _shadowMatchSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.blockConstruction => (
        score: _blockConstructionSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.mazeNavigation => (
        score: _mazeNavigationSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.objectOrientation => (
        score: _objectOrientationSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.spatialGrid => (
        score: _spatialGridSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.shapeTransformation => (
        score: _shapeTransformationSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.isometricBuilder => (
        score: _isometricBuilderSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.colorRush => () {
        final session = _colorRushSessions._decodeRow(row);
        return (
          score: session.replay().points,
          timed: session.mode != TimedChoiceMode.untimed,
        );
      }(),
      GameDefinition.rapidSorting => () {
        final session = _rapidSortingSessions._decodeRow(row);
        return (
          score: session.replay().points,
          timed: session.mode != TimedChoiceMode.untimed,
        );
      }(),
      GameDefinition.symbolSprint => () {
        final session = _symbolSprintSessions._decodeRow(row);
        return (
          score: session.replay().points,
          timed: session.mode != TimedChoiceMode.untimed,
        );
      }(),
      GameDefinition.flashCompare => () {
        final session = _flashCompareSessions._decodeRow(row);
        return (
          score: session.replay().points,
          timed: session.mode != TimedChoiceMode.untimed,
        );
      }(),
      GameDefinition.speedDecision => () {
        final session = _speedDecisionSessions._decodeRow(row);
        return (
          score: session.replay().points,
          timed: session.mode != TimedChoiceMode.untimed,
        );
      }(),
      GameDefinition.numberRush => () {
        final session = _numberRushSessions._decodeRow(row);
        return (
          score: session.replay().points,
          timed: session.mode != TimedChoiceMode.untimed,
        );
      }(),
      GameDefinition.directionRush => () {
        final session = _directionRushSessions._decodeRow(row);
        return (
          score: session.replay().points,
          timed: session.mode != TimedChoiceMode.untimed,
        );
      }(),
      GameDefinition.reflexSwitch => () {
        final session = _reflexSwitchSessions._decodeRow(row);
        return (
          score: session.replay().points,
          timed: session.mode != TimedChoiceMode.untimed,
        );
      }(),
      GameDefinition.colorPattern => (
        score: _colorPatternSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.rhythmPattern => (
        score: _rhythmPatternSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.symmetry => (
        score: _symmetrySessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.patternCompletion => (
        score: _patternCompletionSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.mosaicMatch => (
        score: _mosaicMatchSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.fractalPattern => (
        score: _fractalPatternSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.tilePattern => (
        score: _tilePatternSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.visualAnalogy => (
        score: _visualAnalogySessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.gridTransformation => (
        score: _gridTransformationSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.hiddenRule => (
        score: _hiddenRuleSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.patternSorting => (
        score: _patternSortingSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.sequenceEvolution => (
        score: _sequenceEvolutionSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.multiAttribute => (
        score: _multiAttributeSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.pipeConnect => (
        score: _pipeConnectSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.flowNetwork => (
        score: _flowNetworkSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.sokoban => (
        score: _sokobanSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.unblock => (
        score: _unblockSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.resourcePlanner => (
        score: _resourcePlannerSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.routeOptimizer => (
        score: _routeOptimizerSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.bridgeBuilder => (
        score: _bridgeBuilderSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.circuitPuzzle => (
        score: _circuitPuzzleSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.slidingPuzzle => (
        score: _slidingPuzzleSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.trafficControl => (
        score: _trafficControlSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.gearPuzzle => (
        score: _gearPuzzleSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.chainReaction => (
        score: _chainReactionSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.limitedMoves => (
        score: _limitedMovesSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.splitAttention => () {
        final session = _splitAttentionSessions._decodeRow(row);
        return (
          score: session.replay().points,
          timed: session.mode != TimedChoiceMode.untimed,
        );
      }(),
      GameDefinition.airTraffic => (
        score: _airTrafficSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.trainDispatcher => (
        score: _trainDispatcherSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.kitchenManager => (
        score: _kitchenManagerSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.dualArithmetic => () {
        final session = _dualArithmeticSessions._decodeRow(row);
        return (
          score: session.replay().points,
          timed: session.mode != TimedChoiceMode.untimed,
        );
      }(),
      GameDefinition.signalManager => () {
        final session = _signalManagerSessions._decodeRow(row);
        return (
          score: session.replay().points,
          timed: session.mode != TimedChoiceMode.untimed,
        );
      }(),
      GameDefinition.memoryReaction => () {
        final session = _memoryReactionSessions._decodeRow(row);
        return (
          score: session.replay().points,
          timed: session.mode != TimedChoiceMode.untimed,
        );
      }(),
      GameDefinition.controlCenter => (
        score: _controlCenterSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.synonymMatch => (
        score: _synonymMatchSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.antonymMatch => (
        score: _antonymMatchSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.wordAssociation => (
        score: _wordAssociationSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.sentenceOrder => (
        score: _sentenceOrderSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.missingWord => (
        score: _missingWordSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.readingSprint => (
        score: _readingSprintSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.readingComprehension => (
        score: _readingComprehensionSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.vocabularyRecall => (
        score: _vocabularyRecallSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.spellingChallenge => (
        score: _spellingChallengeSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.grammarFix => (
        score: _grammarFixSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.wordCategories => (
        score: _wordCategoriesSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.verbalAnalogy => (
        score: _verbalAnalogySessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.contextClues => (
        score: _contextCluesSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.wordGrid => (
        score: _wordGridSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.wordGuess => (
        score: _wordGuessSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.fourGroups => (
        score: _fourGroupsSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.brevity => (
        score: _brevitySessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.wordLadder => (
        score: _wordLadderSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.letterHive => (
        score: _letterHiveSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.miniCrossword => (
        score: _miniCrosswordSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.themeSearch => (
        score: _themeSearchSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.nonogram => (
        score: _nonogramSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.logicMines => (
        score: _logicMinesSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.takuzu => (
        score: _takuzuSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.futoshiki => (
        score: _futoshikiSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.skyscrapers => (
        score: _skyscrapersSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.akari => (
        score: _akariSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.kenKen => (
        score: _kenKenSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.starBattle => (
        score: _starBattleSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.mateInOne => (
        score: _mateInOneSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.lightsOut => (
        score: _lightsOutSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.tileMerge => (
        score: _tileMergeSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.dotEstimate => (
        score: _dotEstimateSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.moreOrLess => (
        score: _moreOrLessSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.makeTarget => (
        score: _makeTargetSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.pinballRecall => (
        score: _pinballRecallSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.riverWatch => (
        score: _riverWatchSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.spatialMatch => (
        score: _spatialMatchSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.noRepeat => (
        score: _noRepeatSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.drumBeat => (
        score: _drumBeatSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.towerStack => (
        score: _towerStackSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.numberLink => (
        score: _numberLinkSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.flightPath => (
        score: _flightPathSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.shapeSequence => (
        score: _shapeSequences._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.hanoi => (
        score: _hanoiSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.quickMatch => (
        score: _quickMatches._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.cubeCounting => (
        score: _cubeCountingSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.multiplication => (
        score: _multiplications._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.subtraction => (
        score: _subtractions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.visualSearch => (
        score: _visualSearches._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.focusTarget => (
        score: _focusTargets._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.sudoku => (
        score: _sudokuSessions._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.oddOneOut => (
        score: _oddOneOuts._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.numberSequence => (
        score: _numberSequences._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.cardMatch => (
        score: _cardMatches._decodeRow(row).replay().points,
        timed: false,
      ),
      GameDefinition.sequence => _sequenceResult(
        _sequenceSessions._decodeRow(row),
      ),
    };
    final snapshot = memory
        ? null
        : jsonDecode(row.read<String>('snapshot')) as Map<String, dynamic>;
    final tier = memory
        ? row.read<String>('tier')
        : snapshot!['tier'] as String;
    final variant = switch (game) {
      GameDefinition.color when snapshot!['shapeCue'] == true =>
        HistoryVariant.shapeCues,
      GameDefinition.words ||
      GameDefinition.anagram ||
      GameDefinition.faceName ||
      GameDefinition.storyRecall ||
      GameDefinition.wordRecall
          when snapshot!['language'] == WordLanguage.english.name =>
        HistoryVariant.englishWords,
      GameDefinition.words ||
      GameDefinition.anagram ||
      GameDefinition.faceName ||
      GameDefinition.storyRecall ||
      GameDefinition.wordRecall
          when snapshot!['language'] == WordLanguage.vietnamese.name =>
        HistoryVariant.vietnameseWords,
      GameDefinition.words ||
      GameDefinition.anagram ||
      GameDefinition.faceName ||
      GameDefinition.storyRecall ||
      GameDefinition.wordRecall => HistoryVariant.otherWords,
      GameDefinition.soundMemory
          when snapshot!['mode'] == SoundMemoryMode.audio.name =>
        HistoryVariant.soundCues,
      GameDefinition.soundMemory => HistoryVariant.visualPitchCues,
      GameDefinition.movingTarget
          when snapshot!['mode'] == MovingTargetMode.stepByStep.name =>
        HistoryVariant.stepTracking,
      GameDefinition.movingTarget => HistoryVariant.continuousTracking,
      _ when snapshot?['mode'] == TimedChoiceMode.extended.name =>
        HistoryVariant.extendedTime,
      _ => HistoryVariant.regular,
    };
    return HistoryEntry(
      game: game,
      id: row.read<String>('id'),
      completedAt: DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
      score: result.score,
      maximum: memory ? MemoryRun.roundCount * 100 : 100,
      tier: tier,
      timing: result.timed ? HistoryTiming.timed : HistoryTiming.selfPaced,
      variant: variant,
      language: variant == HistoryVariant.otherWords
          ? WordLanguage.values.byName(snapshot!['language'] as String).code
          : null,
      scoreVersion: memory
          ? row.read<int>('score_version')
          : snapshot!['scoreVersion'] as int,
      activeMs: row.readNullable<int>('active_ms'),
    );
  }

  static ({int score, bool timed}) _mathSprintResult(
    MathSprintSession session,
  ) => (
    score: session.replay().points,
    timed: session.mode == MathSprintMode.timed,
  );

  static ({int score, bool timed}) _attentionSwitchResult(
    AttentionSwitchSession session,
  ) => (
    score: session.replay().points,
    timed: session.mode == AttentionSwitchMode.timed,
  );

  static ({int score, bool timed}) _peripheralFocusResult(
    PeripheralFocusSession session,
  ) => (
    score: session.replay().points,
    timed: session.mode == PeripheralFocusMode.timed,
  );

  static ({int score, bool timed}) _signalWatchResult(
    SignalWatchSession session,
  ) => (
    score: session.replay().points,
    timed: session.mode == SignalWatchMode.timed,
  );

  static ({int score, bool timed}) _selectiveAttentionResult(
    SelectiveAttentionSession session,
  ) => (
    score: session.replay().points,
    timed: session.mode == SelectiveAttentionMode.timed,
  );

  static ({int score, bool timed}) _ignoreNoiseResult(
    IgnoreNoiseSession session,
  ) => (
    score: session.replay().points,
    timed: session.mode == IgnoreNoiseMode.timed,
  );

  static ({int score, bool timed}) _targetCountingResult(
    TargetCountingSession session,
  ) => (
    score: session.replay().points,
    timed: session.mode == TargetCountingMode.timed,
  );

  static ({int score, bool timed}) _scannerResult(
    SymbolScannerSession session,
  ) => (
    score: session.replay().points,
    timed: session.mode == SymbolScannerMode.timed,
  );

  static ({int score, bool timed}) _memoryResult(QueryRow row) {
    final session = MemorySqlStore._decodeRow(row);
    if (!session.isComplete) {
      throw const FormatException('Incomplete game in history.');
    }
    return (score: session.toRun().score, timed: !session.selfPaced);
  }

  static ({int score, bool timed}) _logicResult(LogicSession session) =>
      (score: session.score!.points, timed: false);

  static ({int score, bool timed}) _colorResult(ColorSession session) =>
      (score: session.replay().points, timed: session.timed);

  static ({int score, bool timed}) _dualResult(DualSession session) =>
      (score: session.replay().points, timed: session.timed);

  static ({int score, bool timed}) _sequenceResult(SequenceSession session) => (
    score: session.replay().points,
    timed: session.pace == SequencePace.automatic,
  );
}
