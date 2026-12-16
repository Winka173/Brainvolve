part of 'memory_sql_store.dart';

mixin _DailyTrainingSqlStore on _ReferenceGameStore
    implements DailyTrainingStore {
  Future<MemorySession> start({
    required int seed,
    required MemoryTier tier,
    required bool selfPaced,
    bool measureActiveTime = false,
  });

  @override
  Future<DailyTrainingPlan> loadDailyTraining(
    DateTime localDate,
  ) => _transaction((db) async {
    final calendarDay = DailyTrainingPlan.calendarDay(localDate);
    final latest =
        (await db
                .customSelect('SELECT max(day) AS latest FROM daily_training')
                .getSingle())
            .readNullable<int>('latest');
    final day = latest != null && latest > calendarDay ? latest : calendarDay;
    final existing = await _dailyActivities(db, day);
    if (existing.isNotEmpty) {
      if (existing.length != DailyTrainingPlan.activityCount) {
        throw const FormatException('Incomplete Daily Training plan.');
      }
      return DailyTrainingPlan(day: day, activities: existing);
    }
    final scheduled = DailyTrainingPlan.scheduledGames(day);
    for (final (position, game) in scheduled.indexed) {
      await db.customStatement(
        '''
            INSERT INTO daily_training (day, position, version, game, seed, revision, state)
            VALUES (?, ?, ?, ?, ?, 0, 'ready') ON CONFLICT (day, position) DO NOTHING
          ''',
        [
          day,
          position,
          DailyTrainingPlan.version,
          game.id,
          DailyTrainingPlan.seedFor(day, position, game),
        ],
      );
    }
    return DailyTrainingPlan(
      day: day,
      activities: await _dailyActivities(db, day),
    );
  });

  @override
  Future<void> startDailyActivity(
    DailyActivity activity, {
    required bool vietnameseWords,
    WordLanguage? wordLanguage,
  }) => _transaction((db) async {
    final current = await _openDailyActivity(db, activity);
    final active = await _activeDailyGame(db, current.game);
    if (active != null) {
      if (active.id == current.sessionId && active.seed == current.seed) return;
      throw const DailyTrainingActiveGame();
    }
    final id = await _createDailySession(
      current,
      wordLanguage ??
          (vietnameseWords ? WordLanguage.vietnamese : WordLanguage.english),
    );
    await db.customStatement(
      '''
      UPDATE daily_training SET session_id = ?, state = 'started', revision = revision + 1
      WHERE day = ? AND position = ?
    ''',
      [id, current.day, current.position],
    );
  });

  @override
  Future<void> editDailyActivity(
    DailyActivity activity,
    DailyActivityEdit edit,
  ) => _transaction((db) async {
    final current = await _openDailyActivity(db, activity);
    if (edit == DailyActivityEdit.skip) {
      await db.customStatement(
        '''
            UPDATE daily_training SET state = 'skipped', session_id = NULL, revision = revision + 1
            WHERE day = ? AND position = ?
          ''',
        [current.day, current.position],
      );
      return;
    }
    final used = (await _dailyActivities(
      db,
      current.day,
    )).map((entry) => entry.game).toSet();
    final pool = DailyTrainingPlan.availableGames;
    final start = pool.indexOf(current.game) + 1;
    final game = List.generate(
      pool.length,
      (offset) => pool[(start + offset) % pool.length],
    ).firstWhere((candidate) => !used.contains(candidate));
    await db.customStatement(
      '''
          UPDATE daily_training SET game = ?, seed = ?, state = 'ready', session_id = NULL,
            revision = revision + 1 WHERE day = ? AND position = ?
        ''',
      [
        game.id,
        DailyTrainingPlan.seedFor(current.day, current.position, game),
        current.day,
        current.position,
      ],
    );
  });

  static Future<List<DailyActivity>> _dailyActivities(
    _SessionDatabase db,
    int day,
  ) async {
    final rows = await db
        .customSelect(
          'SELECT * FROM daily_training WHERE day = ? ORDER BY position',
          variables: [Variable<int>(day)],
        )
        .get();
    return List.unmodifiable(rows.map(_readDailyActivity));
  }

  static Future<DailyActivity> _openDailyActivity(
    _SessionDatabase db,
    DailyActivity activity,
  ) async {
    final row = await db
        .customSelect(
          'SELECT * FROM daily_training WHERE day = ? AND position = ?',
          variables: [
            Variable<int>(activity.day),
            Variable<int>(activity.position),
          ],
        )
        .getSingleOrNull();
    if (row != null) {
      final current = _readDailyActivity(row);
      if (!current.closed &&
          current.revision == activity.revision &&
          current.game == activity.game) {
        return current;
      }
    }
    throw const DailyTrainingChanged();
  }

  static DailyActivity _readDailyActivity(QueryRow row) {
    final game = GameDefinition.byId[row.read<String>('game')];
    if (!DailyTrainingPlan.availableGames.contains(game)) {
      throw const FormatException('Invalid Daily Training game.');
    }
    return DailyActivity(
      day: row.read<int>('day'),
      position: row.read<int>('position'),
      game: game!,
      seed: row.read<int>('seed'),
      state: DailyActivityState.values.byName(row.read<String>('state')),
      revision: row.read<int>('revision'),
      sessionId: row.readNullable<String>('session_id'),
    );
  }

  static Future<({String id, int seed})?> _activeDailyGame(
    _SessionDatabase db,
    GameDefinition game,
  ) async {
    final memory = game == GameDefinition.memory;
    final row = await db
        .customSelect(
          memory
              ? 'SELECT id, seed FROM memory_sessions WHERE completed_ms IS NULL'
              : "SELECT id, json_extract(snapshot, '\$.seed') AS seed "
                    'FROM reference_sessions WHERE game = ? AND completed_ms IS NULL',
          variables: [if (!memory) Variable<String>(game.id)],
        )
        .getSingleOrNull();
    return row == null
        ? null
        : (id: row.read<String>('id'), seed: row.read<int>('seed'));
  }

  Future<String> _createDailySession(
    DailyActivity activity,
    WordLanguage wordLanguage,
  ) async {
    final seed = activity.seed;
    return switch (activity.game) {
      GameDefinition.memory => (await start(
        seed: seed,
        tier: MemoryTier.starter,
        selfPaced: true,
        measureActiveTime: true,
      )).id,
      GameDefinition.logic => (await startLogic(
        seed: seed,
        tier: LogicTier.starter,
        measureActiveTime: true,
      )).id,
      GameDefinition.color => (await startColor(
        seed: seed,
        tier: ColorConflictTier.starter,
        timed: false,
        shapeCue: true,
        measureActiveTime: true,
      )).id,
      GameDefinition.addition => (await startAddition(
        seed: seed,
        tier: AdditionTier.starter,
        measureActiveTime: true,
      )).id,
      GameDefinition.rotation => (await startRotation(
        seed: seed,
        tier: RotationTier.starter,
        measureActiveTime: true,
      )).id,
      GameDefinition.words => (await startWords(
        seed: seed,
        tier: WordTier.starter,
        language: wordLanguage,
        measureActiveTime: true,
      )).id,
      GameDefinition.water => (await startWater(
        seed: seed,
        tier: WaterTier.starter,
        measureActiveTime: true,
      )).id,
      GameDefinition.matrix => (await startPattern(
        seed: seed,
        tier: PatternTier.starter,
        measureActiveTime: true,
      )).id,
      GameDefinition.dual => (await startDual(
        seed: seed,
        tier: DualTier.starter,
        timed: false,
        measureActiveTime: true,
      )).id,
      GameDefinition.sequence ||
      GameDefinition.cardMatch ||
      GameDefinition.numberSequence ||
      GameDefinition.oddOneOut ||
      GameDefinition.sudoku ||
      GameDefinition.focusTarget ||
      GameDefinition.visualSearch ||
      GameDefinition.subtraction ||
      GameDefinition.multiplication ||
      GameDefinition.cubeCounting ||
      GameDefinition.quickMatch ||
      GameDefinition.hanoi ||
      GameDefinition.taskSwitching ||
      GameDefinition.anagram ||
      GameDefinition.objectRecall ||
      GameDefinition.numberRecall ||
      GameDefinition.colorRecall ||
      GameDefinition.faceName ||
      GameDefinition.soundMemory ||
      GameDefinition.memoryPath ||
      GameDefinition.hiddenObjects ||
      GameDefinition.flashMemory ||
      GameDefinition.reverseSequence ||
      GameDefinition.symbolRecall ||
      GameDefinition.storyRecall ||
      GameDefinition.wordRecall ||
      GameDefinition.dualMemory ||
      GameDefinition.visualSnapshot ||
      GameDefinition.locationRecall ||
      GameDefinition.memoryMatrix ||
      GameDefinition.nBack ||
      GameDefinition.symbolSequence ||
      GameDefinition.truthLies ||
      GameDefinition.constraintPuzzle ||
      GameDefinition.codeBreaker ||
      GameDefinition.balanceLogic ||
      GameDefinition.orderPuzzle ||
      GameDefinition.deductionCards ||
      GameDefinition.booleanChallenge ||
      GameDefinition.logicGates ||
      GameDefinition.setTheory ||
      GameDefinition.shapeDeduction ||
      GameDefinition.riverCrossing ||
      GameDefinition.knightsTour ||
      GameDefinition.dominoLogic ||
      GameDefinition.ruleDiscovery ||
      GameDefinition.detectiveLogic ||
      GameDefinition.movingTarget ||
      GameDefinition.differenceHunt ||
      GameDefinition.symbolScanner ||
      GameDefinition.focusShift ||
      GameDefinition.targetCounting ||
      GameDefinition.ignoreNoise ||
      GameDefinition.selectiveAttention ||
      GameDefinition.signalWatch ||
      GameDefinition.trailConnect ||
      GameDefinition.peripheralFocus ||
      GameDefinition.visualFilter ||
      GameDefinition.attentionSwitch ||
      GameDefinition.divisionMaster ||
      GameDefinition.numberBalance ||
      GameDefinition.equationBuilder ||
      GameDefinition.missingNumber ||
      GameDefinition.mathSprint ||
      GameDefinition.fractionMatch ||
      GameDefinition.percentageChallenge ||
      GameDefinition.estimation ||
      GameDefinition.numberTower ||
      GameDefinition.mentalArithmetic ||
      GameDefinition.numberSorting ||
      GameDefinition.targetNumber ||
      GameDefinition.primeHunter ||
      GameDefinition.mathMatrix ||
      GameDefinition.ratioPuzzle ||
      GameDefinition.arithmeticPath ||
      GameDefinition.financialMath ||
      GameDefinition.mirrorImage ||
      GameDefinition.paperFolding ||
      GameDefinition.tangram ||
      GameDefinition.shapeAssembly ||
      GameDefinition.perspectiveMatch ||
      GameDefinition.threeDRotation ||
      GameDefinition.shadowMatch ||
      GameDefinition.blockConstruction ||
      GameDefinition.mazeNavigation ||
      GameDefinition.objectOrientation ||
      GameDefinition.spatialGrid ||
      GameDefinition.shapeTransformation ||
      GameDefinition.isometricBuilder ||
      GameDefinition.colorRush ||
      GameDefinition.rapidSorting ||
      GameDefinition.symbolSprint ||
      GameDefinition.flashCompare ||
      GameDefinition.speedDecision ||
      GameDefinition.numberRush ||
      GameDefinition.directionRush ||
      GameDefinition.reflexSwitch ||
      GameDefinition.colorPattern ||
      GameDefinition.rhythmPattern ||
      GameDefinition.symmetry ||
      GameDefinition.patternCompletion ||
      GameDefinition.mosaicMatch ||
      GameDefinition.fractalPattern ||
      GameDefinition.tilePattern ||
      GameDefinition.visualAnalogy ||
      GameDefinition.gridTransformation ||
      GameDefinition.hiddenRule ||
      GameDefinition.patternSorting ||
      GameDefinition.sequenceEvolution ||
      GameDefinition.multiAttribute ||
      GameDefinition.pipeConnect ||
      GameDefinition.flowNetwork ||
      GameDefinition.sokoban ||
      GameDefinition.unblock ||
      GameDefinition.resourcePlanner ||
      GameDefinition.routeOptimizer ||
      GameDefinition.bridgeBuilder ||
      GameDefinition.circuitPuzzle ||
      GameDefinition.slidingPuzzle ||
      GameDefinition.trafficControl ||
      GameDefinition.gearPuzzle ||
      GameDefinition.chainReaction ||
      GameDefinition.limitedMoves ||
      GameDefinition.splitAttention ||
      GameDefinition.airTraffic ||
      GameDefinition.trainDispatcher ||
      GameDefinition.kitchenManager ||
      GameDefinition.dualArithmetic ||
      GameDefinition.signalManager ||
      GameDefinition.memoryReaction ||
      GameDefinition.controlCenter ||
      GameDefinition.synonymMatch ||
      GameDefinition.antonymMatch ||
      GameDefinition.wordAssociation ||
      GameDefinition.sentenceOrder ||
      GameDefinition.missingWord ||
      GameDefinition.readingSprint ||
      GameDefinition.readingComprehension ||
      GameDefinition.vocabularyRecall ||
      GameDefinition.spellingChallenge ||
      GameDefinition.grammarFix ||
      GameDefinition.wordCategories ||
      GameDefinition.verbalAnalogy ||
      GameDefinition.contextClues ||
      GameDefinition.wordGrid ||
      GameDefinition.wordGuess ||
      GameDefinition.fourGroups ||
      GameDefinition.brevity ||
      GameDefinition.wordLadder ||
      GameDefinition.letterHive ||
      GameDefinition.miniCrossword ||
      GameDefinition.themeSearch ||
      GameDefinition.nonogram ||
      GameDefinition.logicMines ||
      GameDefinition.takuzu ||
      GameDefinition.futoshiki ||
      GameDefinition.skyscrapers ||
      GameDefinition.akari ||
      GameDefinition.kenKen ||
      GameDefinition.starBattle ||
      GameDefinition.mateInOne ||
      GameDefinition.lightsOut ||
      GameDefinition.tileMerge ||
      GameDefinition.dotEstimate ||
      GameDefinition.moreOrLess ||
      GameDefinition.makeTarget ||
      GameDefinition.pinballRecall ||
      GameDefinition.riverWatch ||
      GameDefinition.spatialMatch ||
      GameDefinition.noRepeat ||
      GameDefinition.drumBeat ||
      GameDefinition.towerStack ||
      GameDefinition.numberLink ||
      GameDefinition.flightPath ||
      GameDefinition.shapeSequence => throw StateError(
        'This game is outside the Daily Training plan.',
      ),
      GameDefinition.reaction => throw StateError(
        'Daily Training requires self-paced play.',
      ),
    };
  }
}

const _dailyCompletionMatch = '''
  (
    (game = 'MEM01' AND EXISTS (
      SELECT 1 FROM memory_sessions WHERE id = daily_training.session_id
        AND seed = daily_training.seed AND completed_ms IS NOT NULL
    )) OR EXISTS (
      SELECT 1 FROM reference_sessions WHERE game = daily_training.game
        AND id = daily_training.session_id AND completed_ms IS NOT NULL
        AND json_extract(snapshot, '\$.seed') = daily_training.seed
    )
  )
''';

Future<void> _finishDailyActivity(
  _SessionDatabase db,
  String game,
  String id,
) => db.customStatement(
  '''
    UPDATE daily_training SET state = 'completed', revision = revision + 1
    WHERE game = ? AND session_id = ? AND state = 'started' AND $_dailyCompletionMatch
  ''',
  [game, id],
);

Future<void> _reconcileDailyActivities(_SessionDatabase db) =>
    db.customStatement('''
      UPDATE daily_training SET state = 'completed', revision = revision + 1
      WHERE state = 'started' AND $_dailyCompletionMatch
    ''');
