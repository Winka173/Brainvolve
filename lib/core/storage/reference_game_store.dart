part of 'memory_sql_store.dart';

mixin _ReferenceGameStore
    implements
        LogicSessionStore,
        ColorSessionStore,
        AdditionTrainingSessionStore,
        RotationSessionStore,
        ReactionSessionStore,
        WordSessionStore,
        WaterSessionStore,
        PatternSessionStore,
        ExpansionGameStore,
        DualSessionStore {
  Future<_SessionDatabase> _connect();
  Future<T> _transaction<T>(Future<T> Function(_SessionDatabase) action);

  @override
  Future<OddOneOutSession?> activeOddOneOut() async =>
      _oddOneOuts.active(await _connect());

  @override
  Future<OddOneOutSession?> latestOddOneOut() async =>
      _oddOneOuts.latest(await _connect());

  @override
  Future<OddOneOutSession> startOddOneOut({
    required int seed,
    required OddOneOutTier tier,
  }) => _transaction(
    (db) => _oddOneOuts.begin(
      db,
      (id) => OddOneOutSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<OddOneOutSession> saveOddOneOut(
    OddOneOutSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _oddOneOuts.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<OddOneOutSession> saveOddOneOutTime(
    OddOneOutSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _oddOneOuts.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardOddOneOut(OddOneOutSession session) =>
      _transaction((db) => _oddOneOuts.discard(db, session));

  @override
  Future<VisualSearchSession?> activeVisualSearch() async =>
      _visualSearches.active(await _connect());

  @override
  Future<VisualSearchSession?> latestVisualSearch() async =>
      _visualSearches.latest(await _connect());

  @override
  Future<VisualSearchSession> startVisualSearch({
    required int seed,
    required VisualSearchTier tier,
  }) => _transaction(
    (db) => _visualSearches.begin(
      db,
      (id) => VisualSearchSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<VisualSearchSession> saveVisualSearch(
    VisualSearchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _visualSearches.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<VisualSearchSession> saveVisualSearchTime(
    VisualSearchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _visualSearches.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardVisualSearch(VisualSearchSession session) =>
      _transaction((db) => _visualSearches.discard(db, session));

  @override
  Future<MultiplicationSession?> activeMultiplication() async =>
      _multiplications.active(await _connect());

  @override
  Future<MultiplicationSession?> latestMultiplication() async =>
      _multiplications.latest(await _connect());

  @override
  Future<MultiplicationSession> startMultiplication({
    required int seed,
    required MultiplicationTier tier,
  }) => _transaction(
    (db) => _multiplications.begin(
      db,
      (id) => MultiplicationSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MultiplicationSession> saveMultiplication(
    MultiplicationSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _multiplications.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MultiplicationSession> saveMultiplicationTime(
    MultiplicationSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _multiplications.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMultiplication(MultiplicationSession session) =>
      _transaction((db) => _multiplications.discard(db, session));

  @override
  Future<SubtractionSession?> activeSubtraction() async =>
      _subtractions.active(await _connect());

  @override
  Future<SubtractionSession?> latestSubtraction() async =>
      _subtractions.latest(await _connect());

  @override
  Future<SubtractionSession> startSubtraction({
    required int seed,
    required SubtractionTier tier,
  }) => _transaction(
    (db) => _subtractions.begin(
      db,
      (id) => SubtractionSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SubtractionSession> saveSubtraction(
    SubtractionSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _subtractions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SubtractionSession> saveSubtractionTime(
    SubtractionSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _subtractions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSubtraction(SubtractionSession session) =>
      _transaction((db) => _subtractions.discard(db, session));

  @override
  Future<QuickMatchSession?> activeQuickMatch() async =>
      _quickMatches.active(await _connect());

  @override
  Future<QuickMatchSession?> latestQuickMatch() async =>
      _quickMatches.latest(await _connect());

  @override
  Future<QuickMatchSession> startQuickMatch({
    required int seed,
    required QuickMatchTier tier,
  }) => _transaction(
    (db) => _quickMatches.begin(
      db,
      (id) => QuickMatchSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<QuickMatchSession> saveQuickMatch(
    QuickMatchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _quickMatches.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<QuickMatchSession> saveQuickMatchTime(
    QuickMatchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _quickMatches.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardQuickMatch(QuickMatchSession session) =>
      _transaction((db) => _quickMatches.discard(db, session));

  @override
  Future<CubeCountingSession?> activeCubeCounting() async =>
      _cubeCountingSessions.active(await _connect());

  @override
  Future<CubeCountingSession?> latestCubeCounting() async =>
      _cubeCountingSessions.latest(await _connect());

  @override
  Future<CubeCountingSession> startCubeCounting({
    required int seed,
    required CubeCountingTier tier,
  }) => _transaction(
    (db) => _cubeCountingSessions.begin(
      db,
      (id) => CubeCountingSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<CubeCountingSession> saveCubeCounting(
    CubeCountingSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _cubeCountingSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<CubeCountingSession> saveCubeCountingTime(
    CubeCountingSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _cubeCountingSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardCubeCounting(CubeCountingSession session) =>
      _transaction((db) => _cubeCountingSessions.discard(db, session));

  @override
  Future<ShapeSequenceSession?> activeShapeSequence() async =>
      _shapeSequences.active(await _connect());

  @override
  Future<ShapeSequenceSession?> latestShapeSequence() async =>
      _shapeSequences.latest(await _connect());

  @override
  Future<ShapeSequenceSession> startShapeSequence({
    required int seed,
    required ShapeSequenceTier tier,
  }) => _transaction(
    (db) => _shapeSequences.begin(
      db,
      (id) => ShapeSequenceSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ShapeSequenceSession> saveShapeSequence(
    ShapeSequenceSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _shapeSequences.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ShapeSequenceSession> saveShapeSequenceTime(
    ShapeSequenceSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _shapeSequences.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardShapeSequence(ShapeSequenceSession session) =>
      _transaction((db) => _shapeSequences.discard(db, session));

  @override
  Future<TaskSwitchingSession?> activeTaskSwitching() async =>
      _taskSwitches.active(await _connect());

  @override
  Future<TaskSwitchingSession?> latestTaskSwitching() async =>
      _taskSwitches.latest(await _connect());

  @override
  Future<TaskSwitchingSession> startTaskSwitching({
    required int seed,
    required SwitchingTier tier,
  }) => _transaction(
    (db) => _taskSwitches.begin(
      db,
      (id) => TaskSwitchingSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<TaskSwitchingSession> saveTaskSwitching(
    TaskSwitchingSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _taskSwitches.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<TaskSwitchingSession> saveTaskSwitchingTime(
    TaskSwitchingSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _taskSwitches.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardTaskSwitching(TaskSwitchingSession session) =>
      _transaction((db) => _taskSwitches.discard(db, session));

  @override
  Future<ObjectRecallSession?> activeObjectRecall() async =>
      _objectRecall.active(await _connect());

  @override
  Future<ObjectRecallSession?> latestObjectRecall() async =>
      _objectRecall.latest(await _connect());

  @override
  Future<ObjectRecallSession> startObjectRecall({
    required int seed,
    required ObjectRecallTier tier,
  }) => _transaction(
    (db) => _objectRecall.begin(
      db,
      (id) => ObjectRecallSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ObjectRecallSession> saveObjectRecall(
    ObjectRecallSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _objectRecall.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ObjectRecallSession> saveObjectRecallTime(
    ObjectRecallSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _objectRecall.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardObjectRecall(ObjectRecallSession session) =>
      _transaction((db) => _objectRecall.discard(db, session));

  @override
  Future<MemoryPathSession?> activeMemoryPath() async =>
      _memoryPaths.active(await _connect());

  @override
  Future<MemoryPathSession?> latestMemoryPath() async =>
      _memoryPaths.latest(await _connect());

  @override
  Future<MemoryPathSession> startMemoryPath({
    required int seed,
    required MemoryPathTier tier,
  }) => _transaction(
    (db) => _memoryPaths.begin(
      db,
      (id) => MemoryPathSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MemoryPathSession> saveMemoryPath(
    MemoryPathSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _memoryPaths.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MemoryPathSession> saveMemoryPathTime(
    MemoryPathSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _memoryPaths.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMemoryPath(MemoryPathSession session) =>
      _transaction((db) => _memoryPaths.discard(db, session));

  @override
  Future<HiddenObjectsSession?> activeHiddenObjects() async =>
      _hiddenObjects.active(await _connect());

  @override
  Future<HiddenObjectsSession?> latestHiddenObjects() async =>
      _hiddenObjects.latest(await _connect());

  @override
  Future<HiddenObjectsSession> startHiddenObjects({
    required int seed,
    required HiddenObjectsTier tier,
  }) => _transaction(
    (db) => _hiddenObjects.begin(
      db,
      (id) => HiddenObjectsSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<HiddenObjectsSession> saveHiddenObjects(
    HiddenObjectsSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _hiddenObjects.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<HiddenObjectsSession> saveHiddenObjectsTime(
    HiddenObjectsSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _hiddenObjects.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardHiddenObjects(HiddenObjectsSession session) =>
      _transaction((db) => _hiddenObjects.discard(db, session));

  @override
  Future<ReverseSequenceSession?> activeReverseSequence() async =>
      _reverseSequences.active(await _connect());

  @override
  Future<ReverseSequenceSession?> latestReverseSequence() async =>
      _reverseSequences.latest(await _connect());

  @override
  Future<ReverseSequenceSession> startReverseSequence({
    required int seed,
    required ReverseSequenceTier tier,
  }) => _transaction(
    (db) => _reverseSequences.begin(
      db,
      (id) => ReverseSequenceSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ReverseSequenceSession> saveReverseSequence(
    ReverseSequenceSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _reverseSequences.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ReverseSequenceSession> saveReverseSequenceTime(
    ReverseSequenceSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _reverseSequences.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardReverseSequence(ReverseSequenceSession session) =>
      _transaction((db) => _reverseSequences.discard(db, session));

  @override
  Future<SymbolRecallSession?> activeSymbolRecall() async =>
      _symbolRecalls.active(await _connect());

  @override
  Future<SymbolRecallSession?> latestSymbolRecall() async =>
      _symbolRecalls.latest(await _connect());

  @override
  Future<SymbolRecallSession> startSymbolRecall({
    required int seed,
    required SymbolRecallTier tier,
  }) => _transaction(
    (db) => _symbolRecalls.begin(
      db,
      (id) => SymbolRecallSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SymbolRecallSession> saveSymbolRecall(
    SymbolRecallSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _symbolRecalls.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SymbolRecallSession> saveSymbolRecallTime(
    SymbolRecallSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _symbolRecalls.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSymbolRecall(SymbolRecallSession session) =>
      _transaction((db) => _symbolRecalls.discard(db, session));

  @override
  Future<FlashMemorySession?> activeFlashMemory() async =>
      _flashMemories.active(await _connect());

  @override
  Future<FlashMemorySession?> latestFlashMemory() async =>
      _flashMemories.latest(await _connect());

  @override
  Future<FlashMemorySession> startFlashMemory({
    required int seed,
    required FlashMemoryTier tier,
  }) => _transaction(
    (db) => _flashMemories.begin(
      db,
      (id) => FlashMemorySession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<FlashMemorySession> saveFlashMemory(
    FlashMemorySession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _flashMemories.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<FlashMemorySession> saveFlashMemoryTime(
    FlashMemorySession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _flashMemories.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardFlashMemory(FlashMemorySession session) =>
      _transaction((db) => _flashMemories.discard(db, session));

  @override
  Future<ColorRecallSession?> activeColorRecall() async =>
      _colorRecall.active(await _connect());

  @override
  Future<ColorRecallSession?> latestColorRecall() async =>
      _colorRecall.latest(await _connect());

  @override
  Future<ColorRecallSession> startColorRecall({
    required int seed,
    required ColorRecallTier tier,
  }) => _transaction(
    (db) => _colorRecall.begin(
      db,
      (id) => ColorRecallSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ColorRecallSession> saveColorRecall(
    ColorRecallSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _colorRecall.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ColorRecallSession> saveColorRecallTime(
    ColorRecallSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _colorRecall.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardColorRecall(ColorRecallSession session) =>
      _transaction((db) => _colorRecall.discard(db, session));

  @override
  Future<NumberRecallSession?> activeNumberRecall() async =>
      _numberRecall.active(await _connect());

  @override
  Future<NumberRecallSession?> latestNumberRecall() async =>
      _numberRecall.latest(await _connect());

  @override
  Future<NumberRecallSession> startNumberRecall({
    required int seed,
    required NumberRecallTier tier,
  }) => _transaction(
    (db) => _numberRecall.begin(
      db,
      (id) => NumberRecallSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<NumberRecallSession> saveNumberRecall(
    NumberRecallSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _numberRecall.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<NumberRecallSession> saveNumberRecallTime(
    NumberRecallSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _numberRecall.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardNumberRecall(NumberRecallSession session) =>
      _transaction((db) => _numberRecall.discard(db, session));

  @override
  Future<AnagramSession?> activeAnagram() async =>
      _anagrams.active(await _connect());

  @override
  Future<AnagramSession?> latestAnagram() async =>
      _anagrams.latest(await _connect());

  @override
  Future<AnagramSession> startAnagram({
    required int seed,
    required AnagramTier tier,
    required WordLanguage language,
  }) => _transaction(
    (db) => _anagrams.begin(
      db,
      (id) => AnagramSession(
        id: id,
        seed: seed,
        tier: tier,
        language: language,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<AnagramSession> saveAnagram(
    AnagramSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _anagrams.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<AnagramSession> saveAnagramTime(
    AnagramSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _anagrams.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardAnagram(AnagramSession session) =>
      _transaction((db) => _anagrams.discard(db, session));

  @override
  Future<FaceNameSession?> activeFaceName() async =>
      _faceNames.active(await _connect());

  @override
  Future<FaceNameSession?> latestFaceName() async =>
      _faceNames.latest(await _connect());

  @override
  Future<FaceNameSession> startFaceName({
    required int seed,
    required FaceNameTier tier,
    required WordLanguage language,
  }) => _transaction(
    (db) => _faceNames.begin(
      db,
      (id) => FaceNameSession(
        id: id,
        seed: seed,
        tier: tier,
        language: language,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<FaceNameSession> saveFaceName(
    FaceNameSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _faceNames.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<FaceNameSession> saveFaceNameTime(
    FaceNameSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _faceNames.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardFaceName(FaceNameSession session) =>
      _transaction((db) => _faceNames.discard(db, session));

  @override
  Future<StoryRecallSession?> activeStoryRecall() async =>
      _storyRecalls.active(await _connect());

  @override
  Future<StoryRecallSession?> latestStoryRecall() async =>
      _storyRecalls.latest(await _connect());

  @override
  Future<StoryRecallSession> startStoryRecall({
    required int seed,
    required StoryRecallTier tier,
    required WordLanguage language,
  }) => _transaction(
    (db) => _storyRecalls.begin(
      db,
      (id) => StoryRecallSession(
        id: id,
        seed: seed,
        tier: tier,
        language: language,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<StoryRecallSession> saveStoryRecall(
    StoryRecallSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _storyRecalls.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<StoryRecallSession> saveStoryRecallTime(
    StoryRecallSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _storyRecalls.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardStoryRecall(StoryRecallSession session) =>
      _transaction((db) => _storyRecalls.discard(db, session));

  @override
  Future<WordRecallSession?> activeWordRecall() async =>
      _wordRecalls.active(await _connect());

  @override
  Future<WordRecallSession?> latestWordRecall() async =>
      _wordRecalls.latest(await _connect());

  @override
  Future<WordRecallSession> startWordRecall({
    required int seed,
    required WordRecallTier tier,
    required WordLanguage language,
  }) => _transaction(
    (db) => _wordRecalls.begin(
      db,
      (id) => WordRecallSession(
        id: id,
        seed: seed,
        tier: tier,
        language: language,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<WordRecallSession> saveWordRecall(
    WordRecallSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _wordRecalls.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<WordRecallSession> saveWordRecallTime(
    WordRecallSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _wordRecalls.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardWordRecall(WordRecallSession session) =>
      _transaction((db) => _wordRecalls.discard(db, session));

  @override
  Future<DualMemorySession?> activeDualMemory() async =>
      _dualMemorySessions.active(await _connect());

  @override
  Future<DualMemorySession?> latestDualMemory() async =>
      _dualMemorySessions.latest(await _connect());

  @override
  Future<DualMemorySession> startDualMemory({
    required int seed,
    required DualMemoryTier tier,
  }) => _transaction(
    (db) => _dualMemorySessions.begin(
      db,
      (id) => DualMemorySession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<DualMemorySession> saveDualMemory(
    DualMemorySession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _dualMemorySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<DualMemorySession> saveDualMemoryTime(
    DualMemorySession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _dualMemorySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardDualMemory(DualMemorySession session) =>
      _transaction((db) => _dualMemorySessions.discard(db, session));

  @override
  Future<VisualSnapshotSession?> activeVisualSnapshot() async =>
      _visualSnapshots.active(await _connect());

  @override
  Future<VisualSnapshotSession?> latestVisualSnapshot() async =>
      _visualSnapshots.latest(await _connect());

  @override
  Future<VisualSnapshotSession> startVisualSnapshot({
    required int seed,
    required VisualSnapshotTier tier,
  }) => _transaction(
    (db) => _visualSnapshots.begin(
      db,
      (id) => VisualSnapshotSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<VisualSnapshotSession> saveVisualSnapshot(
    VisualSnapshotSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _visualSnapshots.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<VisualSnapshotSession> saveVisualSnapshotTime(
    VisualSnapshotSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _visualSnapshots.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardVisualSnapshot(VisualSnapshotSession session) =>
      _transaction((db) => _visualSnapshots.discard(db, session));

  @override
  Future<LocationRecallSession?> activeLocationRecall() async =>
      _locationRecalls.active(await _connect());

  @override
  Future<LocationRecallSession?> latestLocationRecall() async =>
      _locationRecalls.latest(await _connect());

  @override
  Future<LocationRecallSession> startLocationRecall({
    required int seed,
    required LocationRecallTier tier,
  }) => _transaction(
    (db) => _locationRecalls.begin(
      db,
      (id) => LocationRecallSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<LocationRecallSession> saveLocationRecall(
    LocationRecallSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _locationRecalls.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<LocationRecallSession> saveLocationRecallTime(
    LocationRecallSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _locationRecalls.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardLocationRecall(LocationRecallSession session) =>
      _transaction((db) => _locationRecalls.discard(db, session));

  @override
  Future<MemoryMatrixSession?> activeMemoryMatrix() async =>
      _memoryMatrices.active(await _connect());

  @override
  Future<MemoryMatrixSession?> latestMemoryMatrix() async =>
      _memoryMatrices.latest(await _connect());

  @override
  Future<MemoryMatrixSession> startMemoryMatrix({
    required int seed,
    required MemoryMatrixTier tier,
  }) => _transaction(
    (db) => _memoryMatrices.begin(
      db,
      (id) => MemoryMatrixSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MemoryMatrixSession> saveMemoryMatrix(
    MemoryMatrixSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _memoryMatrices.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MemoryMatrixSession> saveMemoryMatrixTime(
    MemoryMatrixSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _memoryMatrices.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMemoryMatrix(MemoryMatrixSession session) =>
      _transaction((db) => _memoryMatrices.discard(db, session));

  @override
  Future<NBackSession?> activeNBack() async =>
      _nBackSessions.active(await _connect());

  @override
  Future<NBackSession?> latestNBack() async =>
      _nBackSessions.latest(await _connect());

  @override
  Future<NBackSession> startNBack({
    required int seed,
    required NBackTier tier,
  }) => _transaction(
    (db) => _nBackSessions.begin(
      db,
      (id) => NBackSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<NBackSession> saveNBack(
    NBackSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _nBackSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<NBackSession> saveNBackTime(NBackSession previous, int activeMs) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _nBackSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardNBack(NBackSession session) =>
      _transaction((db) => _nBackSessions.discard(db, session));

  @override
  Future<SymbolSequenceSession?> activeSymbolSequence() async =>
      _symbolSequenceSessions.active(await _connect());

  @override
  Future<SymbolSequenceSession?> latestSymbolSequence() async =>
      _symbolSequenceSessions.latest(await _connect());

  @override
  Future<SymbolSequenceSession> startSymbolSequence({
    required int seed,
    required SymbolSequenceTier tier,
  }) => _transaction(
    (db) => _symbolSequenceSessions.begin(
      db,
      (id) => SymbolSequenceSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SymbolSequenceSession> saveSymbolSequence(
    SymbolSequenceSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _symbolSequenceSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SymbolSequenceSession> saveSymbolSequenceTime(
    SymbolSequenceSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _symbolSequenceSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSymbolSequence(SymbolSequenceSession session) =>
      _transaction((db) => _symbolSequenceSessions.discard(db, session));

  @override
  Future<TruthLiesSession?> activeTruthLies() async =>
      _truthLiesSessions.active(await _connect());

  @override
  Future<TruthLiesSession?> latestTruthLies() async =>
      _truthLiesSessions.latest(await _connect());

  @override
  Future<TruthLiesSession> startTruthLies({
    required int seed,
    required TruthLiesTier tier,
  }) => _transaction(
    (db) => _truthLiesSessions.begin(
      db,
      (id) => TruthLiesSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<TruthLiesSession> saveTruthLies(
    TruthLiesSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _truthLiesSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<TruthLiesSession> saveTruthLiesTime(
    TruthLiesSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _truthLiesSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardTruthLies(TruthLiesSession session) =>
      _transaction((db) => _truthLiesSessions.discard(db, session));

  @override
  Future<ConstraintPuzzleSession?> activeConstraintPuzzle() async =>
      _constraintPuzzleSessions.active(await _connect());

  @override
  Future<ConstraintPuzzleSession?> latestConstraintPuzzle() async =>
      _constraintPuzzleSessions.latest(await _connect());

  @override
  Future<ConstraintPuzzleSession> startConstraintPuzzle({
    required int seed,
    required ConstraintPuzzleTier tier,
  }) => _transaction(
    (db) => _constraintPuzzleSessions.begin(
      db,
      (id) => ConstraintPuzzleSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ConstraintPuzzleSession> saveConstraintPuzzle(
    ConstraintPuzzleSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _constraintPuzzleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ConstraintPuzzleSession> saveConstraintPuzzleTime(
    ConstraintPuzzleSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _constraintPuzzleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardConstraintPuzzle(ConstraintPuzzleSession session) =>
      _transaction((db) => _constraintPuzzleSessions.discard(db, session));

  @override
  Future<CodeBreakerSession?> activeCodeBreaker() async =>
      _codeBreakerSessions.active(await _connect());

  @override
  Future<CodeBreakerSession?> latestCodeBreaker() async =>
      _codeBreakerSessions.latest(await _connect());

  @override
  Future<CodeBreakerSession> startCodeBreaker({
    required int seed,
    required CodeBreakerTier tier,
  }) => _transaction(
    (db) => _codeBreakerSessions.begin(
      db,
      (id) => CodeBreakerSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<CodeBreakerSession> saveCodeBreaker(
    CodeBreakerSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _codeBreakerSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<CodeBreakerSession> saveCodeBreakerTime(
    CodeBreakerSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _codeBreakerSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardCodeBreaker(CodeBreakerSession session) =>
      _transaction((db) => _codeBreakerSessions.discard(db, session));

  @override
  Future<BalanceLogicSession?> activeBalanceLogic() async =>
      _balanceLogicSessions.active(await _connect());

  @override
  Future<BalanceLogicSession?> latestBalanceLogic() async =>
      _balanceLogicSessions.latest(await _connect());

  @override
  Future<BalanceLogicSession> startBalanceLogic({
    required int seed,
    required BalanceLogicTier tier,
  }) => _transaction(
    (db) => _balanceLogicSessions.begin(
      db,
      (id) => BalanceLogicSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<BalanceLogicSession> saveBalanceLogic(
    BalanceLogicSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _balanceLogicSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<BalanceLogicSession> saveBalanceLogicTime(
    BalanceLogicSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _balanceLogicSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardBalanceLogic(BalanceLogicSession session) =>
      _transaction((db) => _balanceLogicSessions.discard(db, session));

  @override
  Future<OrderPuzzleSession?> activeOrderPuzzle() async =>
      _orderPuzzleSessions.active(await _connect());

  @override
  Future<OrderPuzzleSession?> latestOrderPuzzle() async =>
      _orderPuzzleSessions.latest(await _connect());

  @override
  Future<OrderPuzzleSession> startOrderPuzzle({
    required int seed,
    required OrderPuzzleTier tier,
  }) => _transaction(
    (db) => _orderPuzzleSessions.begin(
      db,
      (id) => OrderPuzzleSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<OrderPuzzleSession> saveOrderPuzzle(
    OrderPuzzleSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _orderPuzzleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<OrderPuzzleSession> saveOrderPuzzleTime(
    OrderPuzzleSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _orderPuzzleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardOrderPuzzle(OrderPuzzleSession session) =>
      _transaction((db) => _orderPuzzleSessions.discard(db, session));

  @override
  Future<DeductionCardsSession?> activeDeductionCards() async =>
      _deductionCardsSessions.active(await _connect());

  @override
  Future<DeductionCardsSession?> latestDeductionCards() async =>
      _deductionCardsSessions.latest(await _connect());

  @override
  Future<DeductionCardsSession> startDeductionCards({
    required int seed,
    required DeductionCardsTier tier,
  }) => _transaction(
    (db) => _deductionCardsSessions.begin(
      db,
      (id) => DeductionCardsSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<DeductionCardsSession> saveDeductionCards(
    DeductionCardsSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _deductionCardsSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<DeductionCardsSession> saveDeductionCardsTime(
    DeductionCardsSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _deductionCardsSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardDeductionCards(DeductionCardsSession session) =>
      _transaction((db) => _deductionCardsSessions.discard(db, session));

  @override
  Future<BooleanChallengeSession?> activeBooleanChallenge() async =>
      _booleanChallengeSessions.active(await _connect());

  @override
  Future<BooleanChallengeSession?> latestBooleanChallenge() async =>
      _booleanChallengeSessions.latest(await _connect());

  @override
  Future<BooleanChallengeSession> startBooleanChallenge({
    required int seed,
    required BooleanChallengeTier tier,
  }) => _transaction(
    (db) => _booleanChallengeSessions.begin(
      db,
      (id) => BooleanChallengeSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<BooleanChallengeSession> saveBooleanChallenge(
    BooleanChallengeSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _booleanChallengeSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<BooleanChallengeSession> saveBooleanChallengeTime(
    BooleanChallengeSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _booleanChallengeSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardBooleanChallenge(BooleanChallengeSession session) =>
      _transaction((db) => _booleanChallengeSessions.discard(db, session));

  @override
  Future<LogicGatesSession?> activeLogicGates() async =>
      _logicGatesSessions.active(await _connect());

  @override
  Future<LogicGatesSession?> latestLogicGates() async =>
      _logicGatesSessions.latest(await _connect());

  @override
  Future<LogicGatesSession> startLogicGates({
    required int seed,
    required LogicGatesTier tier,
  }) => _transaction(
    (db) => _logicGatesSessions.begin(
      db,
      (id) => LogicGatesSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<LogicGatesSession> saveLogicGates(
    LogicGatesSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _logicGatesSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<LogicGatesSession> saveLogicGatesTime(
    LogicGatesSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _logicGatesSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardLogicGates(LogicGatesSession session) =>
      _transaction((db) => _logicGatesSessions.discard(db, session));

  @override
  Future<SetTheorySession?> activeSetTheory() async =>
      _setTheorySessions.active(await _connect());

  @override
  Future<SetTheorySession?> latestSetTheory() async =>
      _setTheorySessions.latest(await _connect());

  @override
  Future<SetTheorySession> startSetTheory({
    required int seed,
    required SetTheoryTier tier,
  }) => _transaction(
    (db) => _setTheorySessions.begin(
      db,
      (id) => SetTheorySession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SetTheorySession> saveSetTheory(
    SetTheorySession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _setTheorySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SetTheorySession> saveSetTheoryTime(
    SetTheorySession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _setTheorySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSetTheory(SetTheorySession session) =>
      _transaction((db) => _setTheorySessions.discard(db, session));

  @override
  Future<ShapeDeductionSession?> activeShapeDeduction() async =>
      _shapeDeductionSessions.active(await _connect());

  @override
  Future<ShapeDeductionSession?> latestShapeDeduction() async =>
      _shapeDeductionSessions.latest(await _connect());

  @override
  Future<ShapeDeductionSession> startShapeDeduction({
    required int seed,
    required ShapeDeductionTier tier,
  }) => _transaction(
    (db) => _shapeDeductionSessions.begin(
      db,
      (id) => ShapeDeductionSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ShapeDeductionSession> saveShapeDeduction(
    ShapeDeductionSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _shapeDeductionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ShapeDeductionSession> saveShapeDeductionTime(
    ShapeDeductionSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _shapeDeductionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardShapeDeduction(ShapeDeductionSession session) =>
      _transaction((db) => _shapeDeductionSessions.discard(db, session));

  @override
  Future<RiverCrossingSession?> activeRiverCrossing() async =>
      _riverCrossingSessions.active(await _connect());

  @override
  Future<RiverCrossingSession?> latestRiverCrossing() async =>
      _riverCrossingSessions.latest(await _connect());

  @override
  Future<RiverCrossingSession> startRiverCrossing({
    required int seed,
    required RiverCrossingTier tier,
  }) => _transaction(
    (db) => _riverCrossingSessions.begin(
      db,
      (id) => RiverCrossingSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<RiverCrossingSession> saveRiverCrossing(
    RiverCrossingSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _riverCrossingSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<RiverCrossingSession> saveRiverCrossingTime(
    RiverCrossingSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _riverCrossingSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardRiverCrossing(RiverCrossingSession session) =>
      _transaction((db) => _riverCrossingSessions.discard(db, session));

  @override
  Future<KnightsTourSession?> activeKnightsTour() async =>
      _knightsTourSessions.active(await _connect());

  @override
  Future<KnightsTourSession?> latestKnightsTour() async =>
      _knightsTourSessions.latest(await _connect());

  @override
  Future<KnightsTourSession> startKnightsTour({
    required int seed,
    required KnightsTourTier tier,
  }) => _transaction(
    (db) => _knightsTourSessions.begin(
      db,
      (id) => KnightsTourSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<KnightsTourSession> saveKnightsTour(
    KnightsTourSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _knightsTourSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<KnightsTourSession> saveKnightsTourTime(
    KnightsTourSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _knightsTourSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardKnightsTour(KnightsTourSession session) =>
      _transaction((db) => _knightsTourSessions.discard(db, session));

  @override
  Future<DominoLogicSession?> activeDominoLogic() async =>
      _dominoLogicSessions.active(await _connect());

  @override
  Future<DominoLogicSession?> latestDominoLogic() async =>
      _dominoLogicSessions.latest(await _connect());

  @override
  Future<DominoLogicSession> startDominoLogic({
    required int seed,
    required DominoLogicTier tier,
  }) => _transaction(
    (db) => _dominoLogicSessions.begin(
      db,
      (id) => DominoLogicSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<DominoLogicSession> saveDominoLogic(
    DominoLogicSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _dominoLogicSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<DominoLogicSession> saveDominoLogicTime(
    DominoLogicSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _dominoLogicSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardDominoLogic(DominoLogicSession session) =>
      _transaction((db) => _dominoLogicSessions.discard(db, session));

  @override
  Future<RuleDiscoverySession?> activeRuleDiscovery() async =>
      _ruleDiscoverySessions.active(await _connect());

  @override
  Future<RuleDiscoverySession?> latestRuleDiscovery() async =>
      _ruleDiscoverySessions.latest(await _connect());

  @override
  Future<RuleDiscoverySession> startRuleDiscovery({
    required int seed,
    required RuleDiscoveryTier tier,
  }) => _transaction(
    (db) => _ruleDiscoverySessions.begin(
      db,
      (id) => RuleDiscoverySession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<RuleDiscoverySession> saveRuleDiscovery(
    RuleDiscoverySession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _ruleDiscoverySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<RuleDiscoverySession> saveRuleDiscoveryTime(
    RuleDiscoverySession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _ruleDiscoverySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardRuleDiscovery(RuleDiscoverySession session) =>
      _transaction((db) => _ruleDiscoverySessions.discard(db, session));

  @override
  Future<DetectiveLogicSession?> activeDetectiveLogic() async =>
      _detectiveLogicSessions.active(await _connect());

  @override
  Future<DetectiveLogicSession?> latestDetectiveLogic() async =>
      _detectiveLogicSessions.latest(await _connect());

  @override
  Future<DetectiveLogicSession> startDetectiveLogic({
    required int seed,
    required DetectiveLogicTier tier,
  }) => _transaction(
    (db) => _detectiveLogicSessions.begin(
      db,
      (id) => DetectiveLogicSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<DetectiveLogicSession> saveDetectiveLogic(
    DetectiveLogicSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _detectiveLogicSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<DetectiveLogicSession> saveDetectiveLogicTime(
    DetectiveLogicSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _detectiveLogicSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardDetectiveLogic(DetectiveLogicSession session) =>
      _transaction((db) => _detectiveLogicSessions.discard(db, session));

  @override
  Future<MovingTargetSession?> activeMovingTarget() async =>
      _movingTargetSessions.active(await _connect());

  @override
  Future<MovingTargetSession?> latestMovingTarget() async =>
      _movingTargetSessions.latest(await _connect());

  @override
  Future<MovingTargetSession> startMovingTarget({
    required int seed,
    required MovingTargetTier tier,
    required MovingTargetMode mode,
  }) => _transaction(
    (db) => _movingTargetSessions.begin(
      db,
      (id) => MovingTargetSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MovingTargetSession> saveMovingTarget(
    MovingTargetSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _movingTargetSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MovingTargetSession> saveMovingTargetTime(
    MovingTargetSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _movingTargetSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMovingTarget(MovingTargetSession session) =>
      _transaction((db) => _movingTargetSessions.discard(db, session));

  @override
  Future<DifferenceHuntSession?> activeDifferenceHunt() async =>
      _differenceHuntSessions.active(await _connect());

  @override
  Future<DifferenceHuntSession?> latestDifferenceHunt() async =>
      _differenceHuntSessions.latest(await _connect());

  @override
  Future<DifferenceHuntSession> startDifferenceHunt({
    required int seed,
    required DifferenceHuntTier tier,
  }) => _transaction(
    (db) => _differenceHuntSessions.begin(
      db,
      (id) => DifferenceHuntSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<DifferenceHuntSession> saveDifferenceHunt(
    DifferenceHuntSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _differenceHuntSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<DifferenceHuntSession> saveDifferenceHuntTime(
    DifferenceHuntSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _differenceHuntSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardDifferenceHunt(DifferenceHuntSession session) =>
      _transaction((db) => _differenceHuntSessions.discard(db, session));

  @override
  Future<SymbolScannerSession?> activeSymbolScanner() async =>
      _symbolScannerSessions.active(await _connect());

  @override
  Future<SymbolScannerSession?> latestSymbolScanner() async =>
      _symbolScannerSessions.latest(await _connect());

  @override
  Future<SymbolScannerSession> startSymbolScanner({
    required int seed,
    required SymbolScannerTier tier,
    required SymbolScannerMode mode,
  }) => _transaction(
    (db) => _symbolScannerSessions.begin(
      db,
      (id) => SymbolScannerSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SymbolScannerSession> saveSymbolScanner(
    SymbolScannerSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _symbolScannerSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SymbolScannerSession> saveSymbolScannerTime(
    SymbolScannerSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _symbolScannerSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSymbolScanner(SymbolScannerSession session) =>
      _transaction((db) => _symbolScannerSessions.discard(db, session));

  @override
  Future<FocusShiftSession?> activeFocusShift() async =>
      _focusShiftSessions.active(await _connect());

  @override
  Future<FocusShiftSession?> latestFocusShift() async =>
      _focusShiftSessions.latest(await _connect());

  @override
  Future<FocusShiftSession> startFocusShift({
    required int seed,
    required FocusShiftTier tier,
  }) => _transaction(
    (db) => _focusShiftSessions.begin(
      db,
      (id) => FocusShiftSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<FocusShiftSession> saveFocusShift(
    FocusShiftSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _focusShiftSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<FocusShiftSession> saveFocusShiftTime(
    FocusShiftSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _focusShiftSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardFocusShift(FocusShiftSession session) =>
      _transaction((db) => _focusShiftSessions.discard(db, session));

  @override
  Future<TargetCountingSession?> activeTargetCounting() async =>
      _targetCountingSessions.active(await _connect());

  @override
  Future<TargetCountingSession?> latestTargetCounting() async =>
      _targetCountingSessions.latest(await _connect());

  @override
  Future<TargetCountingSession> startTargetCounting({
    required int seed,
    required TargetCountingTier tier,
    required TargetCountingMode mode,
  }) => _transaction(
    (db) => _targetCountingSessions.begin(
      db,
      (id) => TargetCountingSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<TargetCountingSession> saveTargetCounting(
    TargetCountingSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _targetCountingSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<TargetCountingSession> saveTargetCountingTime(
    TargetCountingSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _targetCountingSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardTargetCounting(TargetCountingSession session) =>
      _transaction((db) => _targetCountingSessions.discard(db, session));

  @override
  Future<IgnoreNoiseSession?> activeIgnoreNoise() async =>
      _ignoreNoiseSessions.active(await _connect());

  @override
  Future<IgnoreNoiseSession?> latestIgnoreNoise() async =>
      _ignoreNoiseSessions.latest(await _connect());

  @override
  Future<IgnoreNoiseSession> startIgnoreNoise({
    required int seed,
    required IgnoreNoiseTier tier,
    required IgnoreNoiseMode mode,
  }) => _transaction(
    (db) => _ignoreNoiseSessions.begin(
      db,
      (id) => IgnoreNoiseSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<IgnoreNoiseSession> saveIgnoreNoise(
    IgnoreNoiseSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _ignoreNoiseSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<IgnoreNoiseSession> saveIgnoreNoiseTime(
    IgnoreNoiseSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _ignoreNoiseSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardIgnoreNoise(IgnoreNoiseSession session) =>
      _transaction((db) => _ignoreNoiseSessions.discard(db, session));

  @override
  Future<SelectiveAttentionSession?> activeSelectiveAttention() async =>
      _selectiveAttentionSessions.active(await _connect());

  @override
  Future<SelectiveAttentionSession?> latestSelectiveAttention() async =>
      _selectiveAttentionSessions.latest(await _connect());

  @override
  Future<SelectiveAttentionSession> startSelectiveAttention({
    required int seed,
    required SelectiveAttentionTier tier,
    required SelectiveAttentionMode mode,
  }) => _transaction(
    (db) => _selectiveAttentionSessions.begin(
      db,
      (id) => SelectiveAttentionSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SelectiveAttentionSession> saveSelectiveAttention(
    SelectiveAttentionSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _selectiveAttentionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SelectiveAttentionSession> saveSelectiveAttentionTime(
    SelectiveAttentionSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _selectiveAttentionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSelectiveAttention(SelectiveAttentionSession session) =>
      _transaction((db) => _selectiveAttentionSessions.discard(db, session));

  @override
  Future<SignalWatchSession?> activeSignalWatch() async =>
      _signalWatchSessions.active(await _connect());

  @override
  Future<SignalWatchSession?> latestSignalWatch() async =>
      _signalWatchSessions.latest(await _connect());

  @override
  Future<SignalWatchSession> startSignalWatch({
    required int seed,
    required SignalWatchTier tier,
    required SignalWatchMode mode,
  }) => _transaction(
    (db) => _signalWatchSessions.begin(
      db,
      (id) => SignalWatchSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SignalWatchSession> saveSignalWatch(
    SignalWatchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _signalWatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SignalWatchSession> saveSignalWatchTime(
    SignalWatchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _signalWatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSignalWatch(SignalWatchSession session) =>
      _transaction((db) => _signalWatchSessions.discard(db, session));

  @override
  Future<TrailConnectSession?> activeTrailConnect() async =>
      _trailConnectSessions.active(await _connect());

  @override
  Future<TrailConnectSession?> latestTrailConnect() async =>
      _trailConnectSessions.latest(await _connect());

  @override
  Future<TrailConnectSession> startTrailConnect({
    required int seed,
    required TrailConnectTier tier,
  }) => _transaction(
    (db) => _trailConnectSessions.begin(
      db,
      (id) => TrailConnectSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<TrailConnectSession> saveTrailConnect(
    TrailConnectSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _trailConnectSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<TrailConnectSession> saveTrailConnectTime(
    TrailConnectSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _trailConnectSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardTrailConnect(TrailConnectSession session) =>
      _transaction((db) => _trailConnectSessions.discard(db, session));

  @override
  Future<PeripheralFocusSession?> activePeripheralFocus() async =>
      _peripheralFocusSessions.active(await _connect());

  @override
  Future<PeripheralFocusSession?> latestPeripheralFocus() async =>
      _peripheralFocusSessions.latest(await _connect());

  @override
  Future<PeripheralFocusSession> startPeripheralFocus({
    required int seed,
    required PeripheralFocusTier tier,
    required PeripheralFocusMode mode,
  }) => _transaction(
    (db) => _peripheralFocusSessions.begin(
      db,
      (id) => PeripheralFocusSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<PeripheralFocusSession> savePeripheralFocus(
    PeripheralFocusSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _peripheralFocusSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<PeripheralFocusSession> savePeripheralFocusTime(
    PeripheralFocusSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _peripheralFocusSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardPeripheralFocus(PeripheralFocusSession session) =>
      _transaction((db) => _peripheralFocusSessions.discard(db, session));

  @override
  Future<VisualFilterSession?> activeVisualFilter() async =>
      _visualFilterSessions.active(await _connect());

  @override
  Future<VisualFilterSession?> latestVisualFilter() async =>
      _visualFilterSessions.latest(await _connect());

  @override
  Future<VisualFilterSession> startVisualFilter({
    required int seed,
    required VisualFilterTier tier,
  }) => _transaction(
    (db) => _visualFilterSessions.begin(
      db,
      (id) => VisualFilterSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<VisualFilterSession> saveVisualFilter(
    VisualFilterSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _visualFilterSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<VisualFilterSession> saveVisualFilterTime(
    VisualFilterSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _visualFilterSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardVisualFilter(VisualFilterSession session) =>
      _transaction((db) => _visualFilterSessions.discard(db, session));

  @override
  Future<AttentionSwitchSession?> activeAttentionSwitch() async =>
      _attentionSwitchSessions.active(await _connect());

  @override
  Future<AttentionSwitchSession?> latestAttentionSwitch() async =>
      _attentionSwitchSessions.latest(await _connect());

  @override
  Future<AttentionSwitchSession> startAttentionSwitch({
    required int seed,
    required AttentionSwitchTier tier,
    required AttentionSwitchMode mode,
  }) => _transaction(
    (db) => _attentionSwitchSessions.begin(
      db,
      (id) => AttentionSwitchSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<AttentionSwitchSession> saveAttentionSwitch(
    AttentionSwitchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _attentionSwitchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<AttentionSwitchSession> saveAttentionSwitchTime(
    AttentionSwitchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _attentionSwitchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardAttentionSwitch(AttentionSwitchSession session) =>
      _transaction((db) => _attentionSwitchSessions.discard(db, session));

  @override
  Future<DivisionMasterSession?> activeDivisionMaster() async =>
      _divisionMasterSessions.active(await _connect());

  @override
  Future<DivisionMasterSession?> latestDivisionMaster() async =>
      _divisionMasterSessions.latest(await _connect());

  @override
  Future<DivisionMasterSession> startDivisionMaster({
    required int seed,
    required DivisionMasterTier tier,
  }) => _transaction(
    (db) => _divisionMasterSessions.begin(
      db,
      (id) => DivisionMasterSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<DivisionMasterSession> saveDivisionMaster(
    DivisionMasterSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _divisionMasterSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<DivisionMasterSession> saveDivisionMasterTime(
    DivisionMasterSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _divisionMasterSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardDivisionMaster(DivisionMasterSession session) =>
      _transaction((db) => _divisionMasterSessions.discard(db, session));

  @override
  Future<NumberBalanceSession?> activeNumberBalance() async =>
      _numberBalanceSessions.active(await _connect());

  @override
  Future<NumberBalanceSession?> latestNumberBalance() async =>
      _numberBalanceSessions.latest(await _connect());

  @override
  Future<NumberBalanceSession> startNumberBalance({
    required int seed,
    required NumberBalanceTier tier,
  }) => _transaction(
    (db) => _numberBalanceSessions.begin(
      db,
      (id) => NumberBalanceSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<NumberBalanceSession> saveNumberBalance(
    NumberBalanceSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _numberBalanceSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<NumberBalanceSession> saveNumberBalanceTime(
    NumberBalanceSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _numberBalanceSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardNumberBalance(NumberBalanceSession session) =>
      _transaction((db) => _numberBalanceSessions.discard(db, session));

  @override
  Future<EquationBuilderSession?> activeEquationBuilder() async =>
      _equationBuilderSessions.active(await _connect());

  @override
  Future<EquationBuilderSession?> latestEquationBuilder() async =>
      _equationBuilderSessions.latest(await _connect());

  @override
  Future<EquationBuilderSession> startEquationBuilder({
    required int seed,
    required EquationBuilderTier tier,
  }) => _transaction(
    (db) => _equationBuilderSessions.begin(
      db,
      (id) => EquationBuilderSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<EquationBuilderSession> saveEquationBuilder(
    EquationBuilderSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _equationBuilderSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<EquationBuilderSession> saveEquationBuilderTime(
    EquationBuilderSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _equationBuilderSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardEquationBuilder(EquationBuilderSession session) =>
      _transaction((db) => _equationBuilderSessions.discard(db, session));

  @override
  Future<MissingNumberSession?> activeMissingNumber() async =>
      _missingNumberSessions.active(await _connect());

  @override
  Future<MissingNumberSession?> latestMissingNumber() async =>
      _missingNumberSessions.latest(await _connect());

  @override
  Future<MissingNumberSession> startMissingNumber({
    required int seed,
    required MissingNumberTier tier,
  }) => _transaction(
    (db) => _missingNumberSessions.begin(
      db,
      (id) => MissingNumberSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MissingNumberSession> saveMissingNumber(
    MissingNumberSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _missingNumberSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MissingNumberSession> saveMissingNumberTime(
    MissingNumberSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _missingNumberSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMissingNumber(MissingNumberSession session) =>
      _transaction((db) => _missingNumberSessions.discard(db, session));

  @override
  Future<MathSprintSession?> activeMathSprint() async =>
      _mathSprintSessions.active(await _connect());

  @override
  Future<MathSprintSession?> latestMathSprint() async =>
      _mathSprintSessions.latest(await _connect());

  @override
  Future<MathSprintSession> startMathSprint({
    required int seed,
    required MathSprintTier tier,
    required MathSprintMode mode,
  }) => _transaction(
    (db) => _mathSprintSessions.begin(
      db,
      (id) => MathSprintSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MathSprintSession> saveMathSprint(
    MathSprintSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _mathSprintSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MathSprintSession> saveMathSprintTime(
    MathSprintSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _mathSprintSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMathSprint(MathSprintSession session) =>
      _transaction((db) => _mathSprintSessions.discard(db, session));

  @override
  Future<FractionMatchSession?> activeFractionMatch() async =>
      _fractionMatchSessions.active(await _connect());

  @override
  Future<FractionMatchSession?> latestFractionMatch() async =>
      _fractionMatchSessions.latest(await _connect());

  @override
  Future<FractionMatchSession> startFractionMatch({
    required int seed,
    required FractionMatchTier tier,
  }) => _transaction(
    (db) => _fractionMatchSessions.begin(
      db,
      (id) => FractionMatchSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<FractionMatchSession> saveFractionMatch(
    FractionMatchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _fractionMatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<FractionMatchSession> saveFractionMatchTime(
    FractionMatchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _fractionMatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardFractionMatch(FractionMatchSession session) =>
      _transaction((db) => _fractionMatchSessions.discard(db, session));

  @override
  Future<PercentageChallengeSession?> activePercentageChallenge() async =>
      _percentageChallengeSessions.active(await _connect());

  @override
  Future<PercentageChallengeSession?> latestPercentageChallenge() async =>
      _percentageChallengeSessions.latest(await _connect());

  @override
  Future<PercentageChallengeSession> startPercentageChallenge({
    required int seed,
    required PercentageChallengeTier tier,
  }) => _transaction(
    (db) => _percentageChallengeSessions.begin(
      db,
      (id) => PercentageChallengeSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<PercentageChallengeSession> savePercentageChallenge(
    PercentageChallengeSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _percentageChallengeSessions.save(
        db,
        previous,
        next,
        next.isPrefixOf,
      ),
    );
  }

  @override
  Future<PercentageChallengeSession> savePercentageChallengeTime(
    PercentageChallengeSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _percentageChallengeSessions.save(
        db,
        previous,
        next,
        next.isPrefixOf,
      ),
    );
  }

  @override
  Future<void> discardPercentageChallenge(PercentageChallengeSession session) =>
      _transaction((db) => _percentageChallengeSessions.discard(db, session));

  @override
  Future<EstimationSession?> activeEstimation() async =>
      _estimationSessions.active(await _connect());

  @override
  Future<EstimationSession?> latestEstimation() async =>
      _estimationSessions.latest(await _connect());

  @override
  Future<EstimationSession> startEstimation({
    required int seed,
    required EstimationTier tier,
  }) => _transaction(
    (db) => _estimationSessions.begin(
      db,
      (id) => EstimationSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<EstimationSession> saveEstimation(
    EstimationSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _estimationSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<EstimationSession> saveEstimationTime(
    EstimationSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _estimationSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardEstimation(EstimationSession session) =>
      _transaction((db) => _estimationSessions.discard(db, session));

  @override
  Future<NumberTowerSession?> activeNumberTower() async =>
      _numberTowerSessions.active(await _connect());

  @override
  Future<NumberTowerSession?> latestNumberTower() async =>
      _numberTowerSessions.latest(await _connect());

  @override
  Future<NumberTowerSession> startNumberTower({
    required int seed,
    required NumberTowerTier tier,
  }) => _transaction(
    (db) => _numberTowerSessions.begin(
      db,
      (id) => NumberTowerSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<NumberTowerSession> saveNumberTower(
    NumberTowerSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _numberTowerSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<NumberTowerSession> saveNumberTowerTime(
    NumberTowerSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _numberTowerSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardNumberTower(NumberTowerSession session) =>
      _transaction((db) => _numberTowerSessions.discard(db, session));

  @override
  Future<MentalArithmeticSession?> activeMentalArithmetic() async =>
      _mentalArithmeticSessions.active(await _connect());

  @override
  Future<MentalArithmeticSession?> latestMentalArithmetic() async =>
      _mentalArithmeticSessions.latest(await _connect());

  @override
  Future<MentalArithmeticSession> startMentalArithmetic({
    required int seed,
    required MentalArithmeticTier tier,
  }) => _transaction(
    (db) => _mentalArithmeticSessions.begin(
      db,
      (id) => MentalArithmeticSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MentalArithmeticSession> saveMentalArithmetic(
    MentalArithmeticSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _mentalArithmeticSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MentalArithmeticSession> saveMentalArithmeticTime(
    MentalArithmeticSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _mentalArithmeticSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMentalArithmetic(MentalArithmeticSession session) =>
      _transaction((db) => _mentalArithmeticSessions.discard(db, session));

  @override
  Future<NumberSortingSession?> activeNumberSorting() async =>
      _numberSortingSessions.active(await _connect());

  @override
  Future<NumberSortingSession?> latestNumberSorting() async =>
      _numberSortingSessions.latest(await _connect());

  @override
  Future<NumberSortingSession> startNumberSorting({
    required int seed,
    required NumberSortingTier tier,
  }) => _transaction(
    (db) => _numberSortingSessions.begin(
      db,
      (id) => NumberSortingSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<NumberSortingSession> saveNumberSorting(
    NumberSortingSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _numberSortingSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<NumberSortingSession> saveNumberSortingTime(
    NumberSortingSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _numberSortingSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardNumberSorting(NumberSortingSession session) =>
      _transaction((db) => _numberSortingSessions.discard(db, session));

  @override
  Future<TargetNumberSession?> activeTargetNumber() async =>
      _targetNumberSessions.active(await _connect());

  @override
  Future<TargetNumberSession?> latestTargetNumber() async =>
      _targetNumberSessions.latest(await _connect());

  @override
  Future<TargetNumberSession> startTargetNumber({
    required int seed,
    required TargetNumberTier tier,
  }) => _transaction(
    (db) => _targetNumberSessions.begin(
      db,
      (id) => TargetNumberSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<TargetNumberSession> saveTargetNumber(
    TargetNumberSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _targetNumberSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<TargetNumberSession> saveTargetNumberTime(
    TargetNumberSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _targetNumberSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardTargetNumber(TargetNumberSession session) =>
      _transaction((db) => _targetNumberSessions.discard(db, session));

  @override
  Future<PrimeHunterSession?> activePrimeHunter() async =>
      _primeHunterSessions.active(await _connect());

  @override
  Future<PrimeHunterSession?> latestPrimeHunter() async =>
      _primeHunterSessions.latest(await _connect());

  @override
  Future<PrimeHunterSession> startPrimeHunter({
    required int seed,
    required PrimeHunterTier tier,
  }) => _transaction(
    (db) => _primeHunterSessions.begin(
      db,
      (id) => PrimeHunterSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<PrimeHunterSession> savePrimeHunter(
    PrimeHunterSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _primeHunterSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<PrimeHunterSession> savePrimeHunterTime(
    PrimeHunterSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _primeHunterSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardPrimeHunter(PrimeHunterSession session) =>
      _transaction((db) => _primeHunterSessions.discard(db, session));

  @override
  Future<MathMatrixSession?> activeMathMatrix() async =>
      _mathMatrixSessions.active(await _connect());

  @override
  Future<MathMatrixSession?> latestMathMatrix() async =>
      _mathMatrixSessions.latest(await _connect());

  @override
  Future<MathMatrixSession> startMathMatrix({
    required int seed,
    required MathMatrixTier tier,
  }) => _transaction(
    (db) => _mathMatrixSessions.begin(
      db,
      (id) => MathMatrixSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MathMatrixSession> saveMathMatrix(
    MathMatrixSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _mathMatrixSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MathMatrixSession> saveMathMatrixTime(
    MathMatrixSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _mathMatrixSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMathMatrix(MathMatrixSession session) =>
      _transaction((db) => _mathMatrixSessions.discard(db, session));

  @override
  Future<RatioPuzzleSession?> activeRatioPuzzle() async =>
      _ratioPuzzleSessions.active(await _connect());

  @override
  Future<RatioPuzzleSession?> latestRatioPuzzle() async =>
      _ratioPuzzleSessions.latest(await _connect());

  @override
  Future<RatioPuzzleSession> startRatioPuzzle({
    required int seed,
    required RatioPuzzleTier tier,
  }) => _transaction(
    (db) => _ratioPuzzleSessions.begin(
      db,
      (id) => RatioPuzzleSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<RatioPuzzleSession> saveRatioPuzzle(
    RatioPuzzleSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _ratioPuzzleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<RatioPuzzleSession> saveRatioPuzzleTime(
    RatioPuzzleSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _ratioPuzzleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardRatioPuzzle(RatioPuzzleSession session) =>
      _transaction((db) => _ratioPuzzleSessions.discard(db, session));

  @override
  Future<ArithmeticPathSession?> activeArithmeticPath() async =>
      _arithmeticPathSessions.active(await _connect());

  @override
  Future<ArithmeticPathSession?> latestArithmeticPath() async =>
      _arithmeticPathSessions.latest(await _connect());

  @override
  Future<ArithmeticPathSession> startArithmeticPath({
    required int seed,
    required ArithmeticPathTier tier,
  }) => _transaction(
    (db) => _arithmeticPathSessions.begin(
      db,
      (id) => ArithmeticPathSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ArithmeticPathSession> saveArithmeticPath(
    ArithmeticPathSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _arithmeticPathSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ArithmeticPathSession> saveArithmeticPathTime(
    ArithmeticPathSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _arithmeticPathSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardArithmeticPath(ArithmeticPathSession session) =>
      _transaction((db) => _arithmeticPathSessions.discard(db, session));

  @override
  Future<FinancialMathSession?> activeFinancialMath() async =>
      _financialMathSessions.active(await _connect());

  @override
  Future<FinancialMathSession?> latestFinancialMath() async =>
      _financialMathSessions.latest(await _connect());

  @override
  Future<FinancialMathSession> startFinancialMath({
    required int seed,
    required FinancialMathTier tier,
  }) => _transaction(
    (db) => _financialMathSessions.begin(
      db,
      (id) => FinancialMathSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<FinancialMathSession> saveFinancialMath(
    FinancialMathSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _financialMathSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<FinancialMathSession> saveFinancialMathTime(
    FinancialMathSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _financialMathSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardFinancialMath(FinancialMathSession session) =>
      _transaction((db) => _financialMathSessions.discard(db, session));

  @override
  Future<MirrorImageSession?> activeMirrorImage() async =>
      _mirrorImageSessions.active(await _connect());

  @override
  Future<MirrorImageSession?> latestMirrorImage() async =>
      _mirrorImageSessions.latest(await _connect());

  @override
  Future<MirrorImageSession> startMirrorImage({
    required int seed,
    required MirrorImageTier tier,
  }) => _transaction(
    (db) => _mirrorImageSessions.begin(
      db,
      (id) => MirrorImageSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MirrorImageSession> saveMirrorImage(
    MirrorImageSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _mirrorImageSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MirrorImageSession> saveMirrorImageTime(
    MirrorImageSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _mirrorImageSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMirrorImage(MirrorImageSession session) =>
      _transaction((db) => _mirrorImageSessions.discard(db, session));

  @override
  Future<PaperFoldingSession?> activePaperFolding() async =>
      _paperFoldingSessions.active(await _connect());

  @override
  Future<PaperFoldingSession?> latestPaperFolding() async =>
      _paperFoldingSessions.latest(await _connect());

  @override
  Future<PaperFoldingSession> startPaperFolding({
    required int seed,
    required PaperFoldingTier tier,
  }) => _transaction(
    (db) => _paperFoldingSessions.begin(
      db,
      (id) => PaperFoldingSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<PaperFoldingSession> savePaperFolding(
    PaperFoldingSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _paperFoldingSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<PaperFoldingSession> savePaperFoldingTime(
    PaperFoldingSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _paperFoldingSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardPaperFolding(PaperFoldingSession session) =>
      _transaction((db) => _paperFoldingSessions.discard(db, session));

  @override
  Future<TangramSession?> activeTangram() async =>
      _tangramSessions.active(await _connect());

  @override
  Future<TangramSession?> latestTangram() async =>
      _tangramSessions.latest(await _connect());

  @override
  Future<TangramSession> startTangram({
    required int seed,
    required TangramTier tier,
  }) => _transaction(
    (db) => _tangramSessions.begin(
      db,
      (id) => TangramSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<TangramSession> saveTangram(
    TangramSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _tangramSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<TangramSession> saveTangramTime(
    TangramSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _tangramSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardTangram(TangramSession session) =>
      _transaction((db) => _tangramSessions.discard(db, session));

  @override
  Future<ShapeAssemblySession?> activeShapeAssembly() async =>
      _shapeAssemblySessions.active(await _connect());

  @override
  Future<ShapeAssemblySession?> latestShapeAssembly() async =>
      _shapeAssemblySessions.latest(await _connect());

  @override
  Future<ShapeAssemblySession> startShapeAssembly({
    required int seed,
    required ShapeAssemblyTier tier,
  }) => _transaction(
    (db) => _shapeAssemblySessions.begin(
      db,
      (id) => ShapeAssemblySession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ShapeAssemblySession> saveShapeAssembly(
    ShapeAssemblySession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _shapeAssemblySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ShapeAssemblySession> saveShapeAssemblyTime(
    ShapeAssemblySession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _shapeAssemblySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardShapeAssembly(ShapeAssemblySession session) =>
      _transaction((db) => _shapeAssemblySessions.discard(db, session));

  @override
  Future<PerspectiveMatchSession?> activePerspectiveMatch() async =>
      _perspectiveMatchSessions.active(await _connect());

  @override
  Future<PerspectiveMatchSession?> latestPerspectiveMatch() async =>
      _perspectiveMatchSessions.latest(await _connect());

  @override
  Future<PerspectiveMatchSession> startPerspectiveMatch({
    required int seed,
    required PerspectiveMatchTier tier,
  }) => _transaction(
    (db) => _perspectiveMatchSessions.begin(
      db,
      (id) => PerspectiveMatchSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<PerspectiveMatchSession> savePerspectiveMatch(
    PerspectiveMatchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _perspectiveMatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<PerspectiveMatchSession> savePerspectiveMatchTime(
    PerspectiveMatchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _perspectiveMatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardPerspectiveMatch(PerspectiveMatchSession session) =>
      _transaction((db) => _perspectiveMatchSessions.discard(db, session));

  @override
  Future<ThreeDRotationSession?> activeThreeDRotation() async =>
      _threeDRotationSessions.active(await _connect());

  @override
  Future<ThreeDRotationSession?> latestThreeDRotation() async =>
      _threeDRotationSessions.latest(await _connect());

  @override
  Future<ThreeDRotationSession> startThreeDRotation({
    required int seed,
    required ThreeDRotationTier tier,
  }) => _transaction(
    (db) => _threeDRotationSessions.begin(
      db,
      (id) => ThreeDRotationSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ThreeDRotationSession> saveThreeDRotation(
    ThreeDRotationSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _threeDRotationSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ThreeDRotationSession> saveThreeDRotationTime(
    ThreeDRotationSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _threeDRotationSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardThreeDRotation(ThreeDRotationSession session) =>
      _transaction((db) => _threeDRotationSessions.discard(db, session));

  @override
  Future<ShadowMatchSession?> activeShadowMatch() async =>
      _shadowMatchSessions.active(await _connect());

  @override
  Future<ShadowMatchSession?> latestShadowMatch() async =>
      _shadowMatchSessions.latest(await _connect());

  @override
  Future<ShadowMatchSession> startShadowMatch({
    required int seed,
    required ShadowMatchTier tier,
  }) => _transaction(
    (db) => _shadowMatchSessions.begin(
      db,
      (id) => ShadowMatchSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ShadowMatchSession> saveShadowMatch(
    ShadowMatchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _shadowMatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ShadowMatchSession> saveShadowMatchTime(
    ShadowMatchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _shadowMatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardShadowMatch(ShadowMatchSession session) =>
      _transaction((db) => _shadowMatchSessions.discard(db, session));

  @override
  Future<BlockConstructionSession?> activeBlockConstruction() async =>
      _blockConstructionSessions.active(await _connect());

  @override
  Future<BlockConstructionSession?> latestBlockConstruction() async =>
      _blockConstructionSessions.latest(await _connect());

  @override
  Future<BlockConstructionSession> startBlockConstruction({
    required int seed,
    required BlockConstructionTier tier,
  }) => _transaction(
    (db) => _blockConstructionSessions.begin(
      db,
      (id) => BlockConstructionSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<BlockConstructionSession> saveBlockConstruction(
    BlockConstructionSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _blockConstructionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<BlockConstructionSession> saveBlockConstructionTime(
    BlockConstructionSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _blockConstructionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardBlockConstruction(BlockConstructionSession session) =>
      _transaction((db) => _blockConstructionSessions.discard(db, session));

  @override
  Future<MazeNavigationSession?> activeMazeNavigation() async =>
      _mazeNavigationSessions.active(await _connect());

  @override
  Future<MazeNavigationSession?> latestMazeNavigation() async =>
      _mazeNavigationSessions.latest(await _connect());

  @override
  Future<MazeNavigationSession> startMazeNavigation({
    required int seed,
    required MazeNavigationTier tier,
  }) => _transaction(
    (db) => _mazeNavigationSessions.begin(
      db,
      (id) => MazeNavigationSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MazeNavigationSession> saveMazeNavigation(
    MazeNavigationSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _mazeNavigationSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MazeNavigationSession> saveMazeNavigationTime(
    MazeNavigationSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _mazeNavigationSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMazeNavigation(MazeNavigationSession session) =>
      _transaction((db) => _mazeNavigationSessions.discard(db, session));

  @override
  Future<ObjectOrientationSession?> activeObjectOrientation() async =>
      _objectOrientationSessions.active(await _connect());

  @override
  Future<ObjectOrientationSession?> latestObjectOrientation() async =>
      _objectOrientationSessions.latest(await _connect());

  @override
  Future<ObjectOrientationSession> startObjectOrientation({
    required int seed,
    required ObjectOrientationTier tier,
  }) => _transaction(
    (db) => _objectOrientationSessions.begin(
      db,
      (id) => ObjectOrientationSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ObjectOrientationSession> saveObjectOrientation(
    ObjectOrientationSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _objectOrientationSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ObjectOrientationSession> saveObjectOrientationTime(
    ObjectOrientationSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _objectOrientationSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardObjectOrientation(ObjectOrientationSession session) =>
      _transaction((db) => _objectOrientationSessions.discard(db, session));

  @override
  Future<SpatialGridSession?> activeSpatialGrid() async =>
      _spatialGridSessions.active(await _connect());

  @override
  Future<SpatialGridSession?> latestSpatialGrid() async =>
      _spatialGridSessions.latest(await _connect());

  @override
  Future<SpatialGridSession> startSpatialGrid({
    required int seed,
    required SpatialGridTier tier,
  }) => _transaction(
    (db) => _spatialGridSessions.begin(
      db,
      (id) => SpatialGridSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SpatialGridSession> saveSpatialGrid(
    SpatialGridSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _spatialGridSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SpatialGridSession> saveSpatialGridTime(
    SpatialGridSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _spatialGridSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSpatialGrid(SpatialGridSession session) =>
      _transaction((db) => _spatialGridSessions.discard(db, session));

  @override
  Future<ShapeTransformationSession?> activeShapeTransformation() async =>
      _shapeTransformationSessions.active(await _connect());

  @override
  Future<ShapeTransformationSession?> latestShapeTransformation() async =>
      _shapeTransformationSessions.latest(await _connect());

  @override
  Future<ShapeTransformationSession> startShapeTransformation({
    required int seed,
    required ShapeTransformationTier tier,
  }) => _transaction(
    (db) => _shapeTransformationSessions.begin(
      db,
      (id) => ShapeTransformationSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ShapeTransformationSession> saveShapeTransformation(
    ShapeTransformationSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _shapeTransformationSessions.save(
        db,
        previous,
        next,
        next.isPrefixOf,
      ),
    );
  }

  @override
  Future<ShapeTransformationSession> saveShapeTransformationTime(
    ShapeTransformationSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _shapeTransformationSessions.save(
        db,
        previous,
        next,
        next.isPrefixOf,
      ),
    );
  }

  @override
  Future<void> discardShapeTransformation(ShapeTransformationSession session) =>
      _transaction((db) => _shapeTransformationSessions.discard(db, session));

  @override
  Future<IsometricBuilderSession?> activeIsometricBuilder() async =>
      _isometricBuilderSessions.active(await _connect());

  @override
  Future<IsometricBuilderSession?> latestIsometricBuilder() async =>
      _isometricBuilderSessions.latest(await _connect());

  @override
  Future<IsometricBuilderSession> startIsometricBuilder({
    required int seed,
    required IsometricBuilderTier tier,
  }) => _transaction(
    (db) => _isometricBuilderSessions.begin(
      db,
      (id) => IsometricBuilderSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<IsometricBuilderSession> saveIsometricBuilder(
    IsometricBuilderSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _isometricBuilderSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<IsometricBuilderSession> saveIsometricBuilderTime(
    IsometricBuilderSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _isometricBuilderSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardIsometricBuilder(IsometricBuilderSession session) =>
      _transaction((db) => _isometricBuilderSessions.discard(db, session));

  @override
  Future<ColorRushSession?> activeColorRush() async =>
      _colorRushSessions.active(await _connect());

  @override
  Future<ColorRushSession?> latestColorRush() async =>
      _colorRushSessions.latest(await _connect());

  @override
  Future<ColorRushSession> startColorRush({
    required int seed,
    required ColorRushTier tier,
    required TimedChoiceMode mode,
  }) => _transaction(
    (db) => _colorRushSessions.begin(
      db,
      (id) => ColorRushSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ColorRushSession> saveColorRush(
    ColorRushSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _colorRushSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ColorRushSession> saveColorRushTime(
    ColorRushSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _colorRushSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardColorRush(ColorRushSession session) =>
      _transaction((db) => _colorRushSessions.discard(db, session));

  @override
  Future<RapidSortingSession?> activeRapidSorting() async =>
      _rapidSortingSessions.active(await _connect());

  @override
  Future<RapidSortingSession?> latestRapidSorting() async =>
      _rapidSortingSessions.latest(await _connect());

  @override
  Future<RapidSortingSession> startRapidSorting({
    required int seed,
    required RapidSortingTier tier,
    required TimedChoiceMode mode,
  }) => _transaction(
    (db) => _rapidSortingSessions.begin(
      db,
      (id) => RapidSortingSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<RapidSortingSession> saveRapidSorting(
    RapidSortingSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _rapidSortingSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<RapidSortingSession> saveRapidSortingTime(
    RapidSortingSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _rapidSortingSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardRapidSorting(RapidSortingSession session) =>
      _transaction((db) => _rapidSortingSessions.discard(db, session));

  @override
  Future<SymbolSprintSession?> activeSymbolSprint() async =>
      _symbolSprintSessions.active(await _connect());

  @override
  Future<SymbolSprintSession?> latestSymbolSprint() async =>
      _symbolSprintSessions.latest(await _connect());

  @override
  Future<SymbolSprintSession> startSymbolSprint({
    required int seed,
    required SymbolSprintTier tier,
    required TimedChoiceMode mode,
  }) => _transaction(
    (db) => _symbolSprintSessions.begin(
      db,
      (id) => SymbolSprintSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SymbolSprintSession> saveSymbolSprint(
    SymbolSprintSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _symbolSprintSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SymbolSprintSession> saveSymbolSprintTime(
    SymbolSprintSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _symbolSprintSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSymbolSprint(SymbolSprintSession session) =>
      _transaction((db) => _symbolSprintSessions.discard(db, session));

  @override
  Future<FlashCompareSession?> activeFlashCompare() async =>
      _flashCompareSessions.active(await _connect());

  @override
  Future<FlashCompareSession?> latestFlashCompare() async =>
      _flashCompareSessions.latest(await _connect());

  @override
  Future<FlashCompareSession> startFlashCompare({
    required int seed,
    required FlashCompareTier tier,
    required TimedChoiceMode mode,
  }) => _transaction(
    (db) => _flashCompareSessions.begin(
      db,
      (id) => FlashCompareSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<FlashCompareSession> saveFlashCompare(
    FlashCompareSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _flashCompareSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<FlashCompareSession> saveFlashCompareTime(
    FlashCompareSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _flashCompareSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardFlashCompare(FlashCompareSession session) =>
      _transaction((db) => _flashCompareSessions.discard(db, session));

  @override
  Future<SpeedDecisionSession?> activeSpeedDecision() async =>
      _speedDecisionSessions.active(await _connect());

  @override
  Future<SpeedDecisionSession?> latestSpeedDecision() async =>
      _speedDecisionSessions.latest(await _connect());

  @override
  Future<SpeedDecisionSession> startSpeedDecision({
    required int seed,
    required SpeedDecisionTier tier,
    required TimedChoiceMode mode,
  }) => _transaction(
    (db) => _speedDecisionSessions.begin(
      db,
      (id) => SpeedDecisionSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SpeedDecisionSession> saveSpeedDecision(
    SpeedDecisionSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _speedDecisionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SpeedDecisionSession> saveSpeedDecisionTime(
    SpeedDecisionSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _speedDecisionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSpeedDecision(SpeedDecisionSession session) =>
      _transaction((db) => _speedDecisionSessions.discard(db, session));

  @override
  Future<NumberRushSession?> activeNumberRush() async =>
      _numberRushSessions.active(await _connect());

  @override
  Future<NumberRushSession?> latestNumberRush() async =>
      _numberRushSessions.latest(await _connect());

  @override
  Future<NumberRushSession> startNumberRush({
    required int seed,
    required NumberRushTier tier,
    required TimedChoiceMode mode,
  }) => _transaction(
    (db) => _numberRushSessions.begin(
      db,
      (id) => NumberRushSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<NumberRushSession> saveNumberRush(
    NumberRushSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _numberRushSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<NumberRushSession> saveNumberRushTime(
    NumberRushSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _numberRushSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardNumberRush(NumberRushSession session) =>
      _transaction((db) => _numberRushSessions.discard(db, session));

  @override
  Future<DirectionRushSession?> activeDirectionRush() async =>
      _directionRushSessions.active(await _connect());

  @override
  Future<DirectionRushSession?> latestDirectionRush() async =>
      _directionRushSessions.latest(await _connect());

  @override
  Future<DirectionRushSession> startDirectionRush({
    required int seed,
    required DirectionRushTier tier,
    required TimedChoiceMode mode,
  }) => _transaction(
    (db) => _directionRushSessions.begin(
      db,
      (id) => DirectionRushSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<DirectionRushSession> saveDirectionRush(
    DirectionRushSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _directionRushSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<DirectionRushSession> saveDirectionRushTime(
    DirectionRushSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _directionRushSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardDirectionRush(DirectionRushSession session) =>
      _transaction((db) => _directionRushSessions.discard(db, session));

  @override
  Future<ReflexSwitchSession?> activeReflexSwitch() async =>
      _reflexSwitchSessions.active(await _connect());

  @override
  Future<ReflexSwitchSession?> latestReflexSwitch() async =>
      _reflexSwitchSessions.latest(await _connect());

  @override
  Future<ReflexSwitchSession> startReflexSwitch({
    required int seed,
    required ReflexSwitchTier tier,
    required TimedChoiceMode mode,
  }) => _transaction(
    (db) => _reflexSwitchSessions.begin(
      db,
      (id) => ReflexSwitchSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ReflexSwitchSession> saveReflexSwitch(
    ReflexSwitchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _reflexSwitchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ReflexSwitchSession> saveReflexSwitchTime(
    ReflexSwitchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _reflexSwitchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardReflexSwitch(ReflexSwitchSession session) =>
      _transaction((db) => _reflexSwitchSessions.discard(db, session));

  @override
  Future<ColorPatternSession?> activeColorPattern() async =>
      _colorPatternSessions.active(await _connect());

  @override
  Future<ColorPatternSession?> latestColorPattern() async =>
      _colorPatternSessions.latest(await _connect());

  @override
  Future<ColorPatternSession> startColorPattern({
    required int seed,
    required ColorPatternTier tier,
  }) => _transaction(
    (db) => _colorPatternSessions.begin(
      db,
      (id) => ColorPatternSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ColorPatternSession> saveColorPattern(
    ColorPatternSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _colorPatternSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ColorPatternSession> saveColorPatternTime(
    ColorPatternSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _colorPatternSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardColorPattern(ColorPatternSession session) =>
      _transaction((db) => _colorPatternSessions.discard(db, session));

  @override
  Future<RhythmPatternSession?> activeRhythmPattern() async =>
      _rhythmPatternSessions.active(await _connect());

  @override
  Future<RhythmPatternSession?> latestRhythmPattern() async =>
      _rhythmPatternSessions.latest(await _connect());

  @override
  Future<RhythmPatternSession> startRhythmPattern({
    required int seed,
    required RhythmPatternTier tier,
  }) => _transaction(
    (db) => _rhythmPatternSessions.begin(
      db,
      (id) => RhythmPatternSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<RhythmPatternSession> saveRhythmPattern(
    RhythmPatternSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _rhythmPatternSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<RhythmPatternSession> saveRhythmPatternTime(
    RhythmPatternSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _rhythmPatternSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardRhythmPattern(RhythmPatternSession session) =>
      _transaction((db) => _rhythmPatternSessions.discard(db, session));

  @override
  Future<SymmetrySession?> activeSymmetry() async =>
      _symmetrySessions.active(await _connect());

  @override
  Future<SymmetrySession?> latestSymmetry() async =>
      _symmetrySessions.latest(await _connect());

  @override
  Future<SymmetrySession> startSymmetry({
    required int seed,
    required SymmetryTier tier,
  }) => _transaction(
    (db) => _symmetrySessions.begin(
      db,
      (id) => SymmetrySession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SymmetrySession> saveSymmetry(
    SymmetrySession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _symmetrySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SymmetrySession> saveSymmetryTime(
    SymmetrySession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _symmetrySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSymmetry(SymmetrySession session) =>
      _transaction((db) => _symmetrySessions.discard(db, session));

  @override
  Future<PatternCompletionSession?> activePatternCompletion() async =>
      _patternCompletionSessions.active(await _connect());

  @override
  Future<PatternCompletionSession?> latestPatternCompletion() async =>
      _patternCompletionSessions.latest(await _connect());

  @override
  Future<PatternCompletionSession> startPatternCompletion({
    required int seed,
    required PatternCompletionTier tier,
  }) => _transaction(
    (db) => _patternCompletionSessions.begin(
      db,
      (id) => PatternCompletionSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<PatternCompletionSession> savePatternCompletion(
    PatternCompletionSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _patternCompletionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<PatternCompletionSession> savePatternCompletionTime(
    PatternCompletionSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _patternCompletionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardPatternCompletion(PatternCompletionSession session) =>
      _transaction((db) => _patternCompletionSessions.discard(db, session));

  @override
  Future<MosaicMatchSession?> activeMosaicMatch() async =>
      _mosaicMatchSessions.active(await _connect());

  @override
  Future<MosaicMatchSession?> latestMosaicMatch() async =>
      _mosaicMatchSessions.latest(await _connect());

  @override
  Future<MosaicMatchSession> startMosaicMatch({
    required int seed,
    required MosaicMatchTier tier,
  }) => _transaction(
    (db) => _mosaicMatchSessions.begin(
      db,
      (id) => MosaicMatchSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MosaicMatchSession> saveMosaicMatch(
    MosaicMatchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _mosaicMatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MosaicMatchSession> saveMosaicMatchTime(
    MosaicMatchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _mosaicMatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMosaicMatch(MosaicMatchSession session) =>
      _transaction((db) => _mosaicMatchSessions.discard(db, session));

  @override
  Future<FractalPatternSession?> activeFractalPattern() async =>
      _fractalPatternSessions.active(await _connect());

  @override
  Future<FractalPatternSession?> latestFractalPattern() async =>
      _fractalPatternSessions.latest(await _connect());

  @override
  Future<FractalPatternSession> startFractalPattern({
    required int seed,
    required FractalPatternTier tier,
  }) => _transaction(
    (db) => _fractalPatternSessions.begin(
      db,
      (id) => FractalPatternSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<FractalPatternSession> saveFractalPattern(
    FractalPatternSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _fractalPatternSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<FractalPatternSession> saveFractalPatternTime(
    FractalPatternSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _fractalPatternSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardFractalPattern(FractalPatternSession session) =>
      _transaction((db) => _fractalPatternSessions.discard(db, session));

  @override
  Future<TilePatternSession?> activeTilePattern() async =>
      _tilePatternSessions.active(await _connect());

  @override
  Future<TilePatternSession?> latestTilePattern() async =>
      _tilePatternSessions.latest(await _connect());

  @override
  Future<TilePatternSession> startTilePattern({
    required int seed,
    required TilePatternTier tier,
  }) => _transaction(
    (db) => _tilePatternSessions.begin(
      db,
      (id) => TilePatternSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<TilePatternSession> saveTilePattern(
    TilePatternSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _tilePatternSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<TilePatternSession> saveTilePatternTime(
    TilePatternSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _tilePatternSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardTilePattern(TilePatternSession session) =>
      _transaction((db) => _tilePatternSessions.discard(db, session));

  @override
  Future<VisualAnalogySession?> activeVisualAnalogy() async =>
      _visualAnalogySessions.active(await _connect());

  @override
  Future<VisualAnalogySession?> latestVisualAnalogy() async =>
      _visualAnalogySessions.latest(await _connect());

  @override
  Future<VisualAnalogySession> startVisualAnalogy({
    required int seed,
    required VisualAnalogyTier tier,
  }) => _transaction(
    (db) => _visualAnalogySessions.begin(
      db,
      (id) => VisualAnalogySession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<VisualAnalogySession> saveVisualAnalogy(
    VisualAnalogySession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _visualAnalogySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<VisualAnalogySession> saveVisualAnalogyTime(
    VisualAnalogySession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _visualAnalogySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardVisualAnalogy(VisualAnalogySession session) =>
      _transaction((db) => _visualAnalogySessions.discard(db, session));

  @override
  Future<GridTransformationSession?> activeGridTransformation() async =>
      _gridTransformationSessions.active(await _connect());

  @override
  Future<GridTransformationSession?> latestGridTransformation() async =>
      _gridTransformationSessions.latest(await _connect());

  @override
  Future<GridTransformationSession> startGridTransformation({
    required int seed,
    required GridTransformationTier tier,
  }) => _transaction(
    (db) => _gridTransformationSessions.begin(
      db,
      (id) => GridTransformationSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<GridTransformationSession> saveGridTransformation(
    GridTransformationSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _gridTransformationSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<GridTransformationSession> saveGridTransformationTime(
    GridTransformationSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _gridTransformationSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardGridTransformation(GridTransformationSession session) =>
      _transaction((db) => _gridTransformationSessions.discard(db, session));

  @override
  Future<HiddenRuleSession?> activeHiddenRule() async =>
      _hiddenRuleSessions.active(await _connect());

  @override
  Future<HiddenRuleSession?> latestHiddenRule() async =>
      _hiddenRuleSessions.latest(await _connect());

  @override
  Future<HiddenRuleSession> startHiddenRule({
    required int seed,
    required HiddenRuleTier tier,
  }) => _transaction(
    (db) => _hiddenRuleSessions.begin(
      db,
      (id) => HiddenRuleSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<HiddenRuleSession> saveHiddenRule(
    HiddenRuleSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _hiddenRuleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<HiddenRuleSession> saveHiddenRuleTime(
    HiddenRuleSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _hiddenRuleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardHiddenRule(HiddenRuleSession session) =>
      _transaction((db) => _hiddenRuleSessions.discard(db, session));

  @override
  Future<PatternSortingSession?> activePatternSorting() async =>
      _patternSortingSessions.active(await _connect());

  @override
  Future<PatternSortingSession?> latestPatternSorting() async =>
      _patternSortingSessions.latest(await _connect());

  @override
  Future<PatternSortingSession> startPatternSorting({
    required int seed,
    required PatternSortingTier tier,
  }) => _transaction(
    (db) => _patternSortingSessions.begin(
      db,
      (id) => PatternSortingSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<PatternSortingSession> savePatternSorting(
    PatternSortingSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _patternSortingSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<PatternSortingSession> savePatternSortingTime(
    PatternSortingSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _patternSortingSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardPatternSorting(PatternSortingSession session) =>
      _transaction((db) => _patternSortingSessions.discard(db, session));

  @override
  Future<SequenceEvolutionSession?> activeSequenceEvolution() async =>
      _sequenceEvolutionSessions.active(await _connect());

  @override
  Future<SequenceEvolutionSession?> latestSequenceEvolution() async =>
      _sequenceEvolutionSessions.latest(await _connect());

  @override
  Future<SequenceEvolutionSession> startSequenceEvolution({
    required int seed,
    required SequenceEvolutionTier tier,
  }) => _transaction(
    (db) => _sequenceEvolutionSessions.begin(
      db,
      (id) => SequenceEvolutionSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SequenceEvolutionSession> saveSequenceEvolution(
    SequenceEvolutionSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _sequenceEvolutionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SequenceEvolutionSession> saveSequenceEvolutionTime(
    SequenceEvolutionSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _sequenceEvolutionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSequenceEvolution(SequenceEvolutionSession session) =>
      _transaction((db) => _sequenceEvolutionSessions.discard(db, session));

  @override
  Future<MultiAttributeSession?> activeMultiAttribute() async =>
      _multiAttributeSessions.active(await _connect());

  @override
  Future<MultiAttributeSession?> latestMultiAttribute() async =>
      _multiAttributeSessions.latest(await _connect());

  @override
  Future<MultiAttributeSession> startMultiAttribute({
    required int seed,
    required MultiAttributeTier tier,
  }) => _transaction(
    (db) => _multiAttributeSessions.begin(
      db,
      (id) => MultiAttributeSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MultiAttributeSession> saveMultiAttribute(
    MultiAttributeSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _multiAttributeSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MultiAttributeSession> saveMultiAttributeTime(
    MultiAttributeSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _multiAttributeSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMultiAttribute(MultiAttributeSession session) =>
      _transaction((db) => _multiAttributeSessions.discard(db, session));

  @override
  Future<PipeConnectSession?> activePipeConnect() async =>
      _pipeConnectSessions.active(await _connect());

  @override
  Future<PipeConnectSession?> latestPipeConnect() async =>
      _pipeConnectSessions.latest(await _connect());

  @override
  Future<PipeConnectSession> startPipeConnect({
    required int seed,
    required PipeConnectTier tier,
  }) => _transaction(
    (db) => _pipeConnectSessions.begin(
      db,
      (id) => PipeConnectSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<PipeConnectSession> savePipeConnect(
    PipeConnectSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _pipeConnectSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<PipeConnectSession> savePipeConnectTime(
    PipeConnectSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _pipeConnectSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardPipeConnect(PipeConnectSession session) =>
      _transaction((db) => _pipeConnectSessions.discard(db, session));

  @override
  Future<FlowNetworkSession?> activeFlowNetwork() async =>
      _flowNetworkSessions.active(await _connect());

  @override
  Future<FlowNetworkSession?> latestFlowNetwork() async =>
      _flowNetworkSessions.latest(await _connect());

  @override
  Future<FlowNetworkSession> startFlowNetwork({
    required int seed,
    required FlowNetworkTier tier,
  }) => _transaction(
    (db) => _flowNetworkSessions.begin(
      db,
      (id) => FlowNetworkSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<FlowNetworkSession> saveFlowNetwork(
    FlowNetworkSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _flowNetworkSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<FlowNetworkSession> saveFlowNetworkTime(
    FlowNetworkSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _flowNetworkSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardFlowNetwork(FlowNetworkSession session) =>
      _transaction((db) => _flowNetworkSessions.discard(db, session));

  @override
  Future<SokobanSession?> activeSokoban() async =>
      _sokobanSessions.active(await _connect());

  @override
  Future<SokobanSession?> latestSokoban() async =>
      _sokobanSessions.latest(await _connect());

  @override
  Future<SokobanSession> startSokoban({
    required int seed,
    required SokobanTier tier,
  }) => _transaction(
    (db) => _sokobanSessions.begin(
      db,
      (id) => SokobanSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SokobanSession> saveSokoban(
    SokobanSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _sokobanSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SokobanSession> saveSokobanTime(
    SokobanSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _sokobanSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSokoban(SokobanSession session) =>
      _transaction((db) => _sokobanSessions.discard(db, session));

  @override
  Future<UnblockSession?> activeUnblock() async =>
      _unblockSessions.active(await _connect());

  @override
  Future<UnblockSession?> latestUnblock() async =>
      _unblockSessions.latest(await _connect());

  @override
  Future<UnblockSession> startUnblock({
    required int seed,
    required UnblockTier tier,
  }) => _transaction(
    (db) => _unblockSessions.begin(
      db,
      (id) => UnblockSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<UnblockSession> saveUnblock(
    UnblockSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _unblockSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<UnblockSession> saveUnblockTime(
    UnblockSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _unblockSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardUnblock(UnblockSession session) =>
      _transaction((db) => _unblockSessions.discard(db, session));

  @override
  Future<ResourcePlannerSession?> activeResourcePlanner() async =>
      _resourcePlannerSessions.active(await _connect());

  @override
  Future<ResourcePlannerSession?> latestResourcePlanner() async =>
      _resourcePlannerSessions.latest(await _connect());

  @override
  Future<ResourcePlannerSession> startResourcePlanner({
    required int seed,
    required ResourcePlannerTier tier,
  }) => _transaction(
    (db) => _resourcePlannerSessions.begin(
      db,
      (id) => ResourcePlannerSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ResourcePlannerSession> saveResourcePlanner(
    ResourcePlannerSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _resourcePlannerSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ResourcePlannerSession> saveResourcePlannerTime(
    ResourcePlannerSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _resourcePlannerSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardResourcePlanner(ResourcePlannerSession session) =>
      _transaction((db) => _resourcePlannerSessions.discard(db, session));

  @override
  Future<RouteOptimizerSession?> activeRouteOptimizer() async =>
      _routeOptimizerSessions.active(await _connect());

  @override
  Future<RouteOptimizerSession?> latestRouteOptimizer() async =>
      _routeOptimizerSessions.latest(await _connect());

  @override
  Future<RouteOptimizerSession> startRouteOptimizer({
    required int seed,
    required RouteOptimizerTier tier,
  }) => _transaction(
    (db) => _routeOptimizerSessions.begin(
      db,
      (id) => RouteOptimizerSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<RouteOptimizerSession> saveRouteOptimizer(
    RouteOptimizerSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _routeOptimizerSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<RouteOptimizerSession> saveRouteOptimizerTime(
    RouteOptimizerSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _routeOptimizerSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardRouteOptimizer(RouteOptimizerSession session) =>
      _transaction((db) => _routeOptimizerSessions.discard(db, session));

  @override
  Future<BridgeBuilderSession?> activeBridgeBuilder() async =>
      _bridgeBuilderSessions.active(await _connect());

  @override
  Future<BridgeBuilderSession?> latestBridgeBuilder() async =>
      _bridgeBuilderSessions.latest(await _connect());

  @override
  Future<BridgeBuilderSession> startBridgeBuilder({
    required int seed,
    required BridgeBuilderTier tier,
  }) => _transaction(
    (db) => _bridgeBuilderSessions.begin(
      db,
      (id) => BridgeBuilderSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<BridgeBuilderSession> saveBridgeBuilder(
    BridgeBuilderSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _bridgeBuilderSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<BridgeBuilderSession> saveBridgeBuilderTime(
    BridgeBuilderSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _bridgeBuilderSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardBridgeBuilder(BridgeBuilderSession session) =>
      _transaction((db) => _bridgeBuilderSessions.discard(db, session));

  @override
  Future<CircuitPuzzleSession?> activeCircuitPuzzle() async =>
      _circuitPuzzleSessions.active(await _connect());

  @override
  Future<CircuitPuzzleSession?> latestCircuitPuzzle() async =>
      _circuitPuzzleSessions.latest(await _connect());

  @override
  Future<CircuitPuzzleSession> startCircuitPuzzle({
    required int seed,
    required CircuitPuzzleTier tier,
  }) => _transaction(
    (db) => _circuitPuzzleSessions.begin(
      db,
      (id) => CircuitPuzzleSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<CircuitPuzzleSession> saveCircuitPuzzle(
    CircuitPuzzleSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _circuitPuzzleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<CircuitPuzzleSession> saveCircuitPuzzleTime(
    CircuitPuzzleSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _circuitPuzzleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardCircuitPuzzle(CircuitPuzzleSession session) =>
      _transaction((db) => _circuitPuzzleSessions.discard(db, session));

  @override
  Future<SlidingPuzzleSession?> activeSlidingPuzzle() async =>
      _slidingPuzzleSessions.active(await _connect());

  @override
  Future<SlidingPuzzleSession?> latestSlidingPuzzle() async =>
      _slidingPuzzleSessions.latest(await _connect());

  @override
  Future<SlidingPuzzleSession> startSlidingPuzzle({
    required int seed,
    required SlidingPuzzleTier tier,
  }) => _transaction(
    (db) => _slidingPuzzleSessions.begin(
      db,
      (id) => SlidingPuzzleSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SlidingPuzzleSession> saveSlidingPuzzle(
    SlidingPuzzleSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _slidingPuzzleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SlidingPuzzleSession> saveSlidingPuzzleTime(
    SlidingPuzzleSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _slidingPuzzleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSlidingPuzzle(SlidingPuzzleSession session) =>
      _transaction((db) => _slidingPuzzleSessions.discard(db, session));

  @override
  Future<TrafficControlSession?> activeTrafficControl() async =>
      _trafficControlSessions.active(await _connect());

  @override
  Future<TrafficControlSession?> latestTrafficControl() async =>
      _trafficControlSessions.latest(await _connect());

  @override
  Future<TrafficControlSession> startTrafficControl({
    required int seed,
    required TrafficControlTier tier,
  }) => _transaction(
    (db) => _trafficControlSessions.begin(
      db,
      (id) => TrafficControlSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<TrafficControlSession> saveTrafficControl(
    TrafficControlSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _trafficControlSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<TrafficControlSession> saveTrafficControlTime(
    TrafficControlSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _trafficControlSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardTrafficControl(TrafficControlSession session) =>
      _transaction((db) => _trafficControlSessions.discard(db, session));

  @override
  Future<GearPuzzleSession?> activeGearPuzzle() async =>
      _gearPuzzleSessions.active(await _connect());

  @override
  Future<GearPuzzleSession?> latestGearPuzzle() async =>
      _gearPuzzleSessions.latest(await _connect());

  @override
  Future<GearPuzzleSession> startGearPuzzle({
    required int seed,
    required GearPuzzleTier tier,
  }) => _transaction(
    (db) => _gearPuzzleSessions.begin(
      db,
      (id) => GearPuzzleSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<GearPuzzleSession> saveGearPuzzle(
    GearPuzzleSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _gearPuzzleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<GearPuzzleSession> saveGearPuzzleTime(
    GearPuzzleSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _gearPuzzleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardGearPuzzle(GearPuzzleSession session) =>
      _transaction((db) => _gearPuzzleSessions.discard(db, session));

  @override
  Future<ChainReactionSession?> activeChainReaction() async =>
      _chainReactionSessions.active(await _connect());

  @override
  Future<ChainReactionSession?> latestChainReaction() async =>
      _chainReactionSessions.latest(await _connect());

  @override
  Future<ChainReactionSession> startChainReaction({
    required int seed,
    required ChainReactionTier tier,
  }) => _transaction(
    (db) => _chainReactionSessions.begin(
      db,
      (id) => ChainReactionSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ChainReactionSession> saveChainReaction(
    ChainReactionSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _chainReactionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ChainReactionSession> saveChainReactionTime(
    ChainReactionSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _chainReactionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardChainReaction(ChainReactionSession session) =>
      _transaction((db) => _chainReactionSessions.discard(db, session));

  @override
  Future<LimitedMovesSession?> activeLimitedMoves() async =>
      _limitedMovesSessions.active(await _connect());

  @override
  Future<LimitedMovesSession?> latestLimitedMoves() async =>
      _limitedMovesSessions.latest(await _connect());

  @override
  Future<LimitedMovesSession> startLimitedMoves({
    required int seed,
    required LimitedMovesTier tier,
  }) => _transaction(
    (db) => _limitedMovesSessions.begin(
      db,
      (id) => LimitedMovesSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<LimitedMovesSession> saveLimitedMoves(
    LimitedMovesSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _limitedMovesSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<LimitedMovesSession> saveLimitedMovesTime(
    LimitedMovesSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _limitedMovesSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardLimitedMoves(LimitedMovesSession session) =>
      _transaction((db) => _limitedMovesSessions.discard(db, session));

  @override
  Future<SplitAttentionSession?> activeSplitAttention() async =>
      _splitAttentionSessions.active(await _connect());

  @override
  Future<SplitAttentionSession?> latestSplitAttention() async =>
      _splitAttentionSessions.latest(await _connect());

  @override
  Future<SplitAttentionSession> startSplitAttention({
    required int seed,
    required SplitAttentionTier tier,
    required TimedChoiceMode mode,
  }) => _transaction(
    (db) => _splitAttentionSessions.begin(
      db,
      (id) => SplitAttentionSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SplitAttentionSession> saveSplitAttention(
    SplitAttentionSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _splitAttentionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SplitAttentionSession> saveSplitAttentionTime(
    SplitAttentionSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _splitAttentionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSplitAttention(SplitAttentionSession session) =>
      _transaction((db) => _splitAttentionSessions.discard(db, session));

  @override
  Future<AirTrafficSession?> activeAirTraffic() async =>
      _airTrafficSessions.active(await _connect());

  @override
  Future<AirTrafficSession?> latestAirTraffic() async =>
      _airTrafficSessions.latest(await _connect());

  @override
  Future<AirTrafficSession> startAirTraffic({
    required int seed,
    required AirTrafficTier tier,
  }) => _transaction(
    (db) => _airTrafficSessions.begin(
      db,
      (id) => AirTrafficSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<AirTrafficSession> saveAirTraffic(
    AirTrafficSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _airTrafficSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<AirTrafficSession> saveAirTrafficTime(
    AirTrafficSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _airTrafficSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardAirTraffic(AirTrafficSession session) =>
      _transaction((db) => _airTrafficSessions.discard(db, session));

  @override
  Future<TrainDispatcherSession?> activeTrainDispatcher() async =>
      _trainDispatcherSessions.active(await _connect());

  @override
  Future<TrainDispatcherSession?> latestTrainDispatcher() async =>
      _trainDispatcherSessions.latest(await _connect());

  @override
  Future<TrainDispatcherSession> startTrainDispatcher({
    required int seed,
    required TrainDispatcherTier tier,
  }) => _transaction(
    (db) => _trainDispatcherSessions.begin(
      db,
      (id) => TrainDispatcherSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<TrainDispatcherSession> saveTrainDispatcher(
    TrainDispatcherSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _trainDispatcherSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<TrainDispatcherSession> saveTrainDispatcherTime(
    TrainDispatcherSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _trainDispatcherSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardTrainDispatcher(TrainDispatcherSession session) =>
      _transaction((db) => _trainDispatcherSessions.discard(db, session));

  @override
  Future<KitchenManagerSession?> activeKitchenManager() async =>
      _kitchenManagerSessions.active(await _connect());

  @override
  Future<KitchenManagerSession?> latestKitchenManager() async =>
      _kitchenManagerSessions.latest(await _connect());

  @override
  Future<KitchenManagerSession> startKitchenManager({
    required int seed,
    required KitchenManagerTier tier,
  }) => _transaction(
    (db) => _kitchenManagerSessions.begin(
      db,
      (id) => KitchenManagerSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<KitchenManagerSession> saveKitchenManager(
    KitchenManagerSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _kitchenManagerSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<KitchenManagerSession> saveKitchenManagerTime(
    KitchenManagerSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _kitchenManagerSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardKitchenManager(KitchenManagerSession session) =>
      _transaction((db) => _kitchenManagerSessions.discard(db, session));

  @override
  Future<DualArithmeticSession?> activeDualArithmetic() async =>
      _dualArithmeticSessions.active(await _connect());

  @override
  Future<DualArithmeticSession?> latestDualArithmetic() async =>
      _dualArithmeticSessions.latest(await _connect());

  @override
  Future<DualArithmeticSession> startDualArithmetic({
    required int seed,
    required DualArithmeticTier tier,
    required TimedChoiceMode mode,
  }) => _transaction(
    (db) => _dualArithmeticSessions.begin(
      db,
      (id) => DualArithmeticSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<DualArithmeticSession> saveDualArithmetic(
    DualArithmeticSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _dualArithmeticSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<DualArithmeticSession> saveDualArithmeticTime(
    DualArithmeticSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _dualArithmeticSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardDualArithmetic(DualArithmeticSession session) =>
      _transaction((db) => _dualArithmeticSessions.discard(db, session));

  @override
  Future<SignalManagerSession?> activeSignalManager() async =>
      _signalManagerSessions.active(await _connect());

  @override
  Future<SignalManagerSession?> latestSignalManager() async =>
      _signalManagerSessions.latest(await _connect());

  @override
  Future<SignalManagerSession> startSignalManager({
    required int seed,
    required SignalManagerTier tier,
    required TimedChoiceMode mode,
  }) => _transaction(
    (db) => _signalManagerSessions.begin(
      db,
      (id) => SignalManagerSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SignalManagerSession> saveSignalManager(
    SignalManagerSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _signalManagerSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SignalManagerSession> saveSignalManagerTime(
    SignalManagerSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _signalManagerSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSignalManager(SignalManagerSession session) =>
      _transaction((db) => _signalManagerSessions.discard(db, session));

  @override
  Future<MemoryReactionSession?> activeMemoryReaction() async =>
      _memoryReactionSessions.active(await _connect());

  @override
  Future<MemoryReactionSession?> latestMemoryReaction() async =>
      _memoryReactionSessions.latest(await _connect());

  @override
  Future<MemoryReactionSession> startMemoryReaction({
    required int seed,
    required MemoryReactionTier tier,
    required TimedChoiceMode mode,
  }) => _transaction(
    (db) => _memoryReactionSessions.begin(
      db,
      (id) => MemoryReactionSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: const [],
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MemoryReactionSession> saveMemoryReaction(
    MemoryReactionSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _memoryReactionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MemoryReactionSession> saveMemoryReactionTime(
    MemoryReactionSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _memoryReactionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMemoryReaction(MemoryReactionSession session) =>
      _transaction((db) => _memoryReactionSessions.discard(db, session));

  @override
  Future<ControlCenterSession?> activeControlCenter() async =>
      _controlCenterSessions.active(await _connect());

  @override
  Future<ControlCenterSession?> latestControlCenter() async =>
      _controlCenterSessions.latest(await _connect());

  @override
  Future<ControlCenterSession> startControlCenter({
    required int seed,
    required ControlCenterTier tier,
  }) => _transaction(
    (db) => _controlCenterSessions.begin(
      db,
      (id) => ControlCenterSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ControlCenterSession> saveControlCenter(
    ControlCenterSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _controlCenterSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ControlCenterSession> saveControlCenterTime(
    ControlCenterSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _controlCenterSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardControlCenter(ControlCenterSession session) =>
      _transaction((db) => _controlCenterSessions.discard(db, session));

  @override
  Future<SynonymMatchSession?> activeSynonymMatch() async =>
      _synonymMatchSessions.active(await _connect());

  @override
  Future<SynonymMatchSession?> latestSynonymMatch() async =>
      _synonymMatchSessions.latest(await _connect());

  @override
  Future<SynonymMatchSession> startSynonymMatch({
    required int seed,
    required SynonymMatchTier tier,
  }) => _transaction(
    (db) => _synonymMatchSessions.begin(
      db,
      (id) => SynonymMatchSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SynonymMatchSession> saveSynonymMatch(
    SynonymMatchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _synonymMatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SynonymMatchSession> saveSynonymMatchTime(
    SynonymMatchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _synonymMatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSynonymMatch(SynonymMatchSession session) =>
      _transaction((db) => _synonymMatchSessions.discard(db, session));

  @override
  Future<AntonymMatchSession?> activeAntonymMatch() async =>
      _antonymMatchSessions.active(await _connect());

  @override
  Future<AntonymMatchSession?> latestAntonymMatch() async =>
      _antonymMatchSessions.latest(await _connect());

  @override
  Future<AntonymMatchSession> startAntonymMatch({
    required int seed,
    required AntonymMatchTier tier,
  }) => _transaction(
    (db) => _antonymMatchSessions.begin(
      db,
      (id) => AntonymMatchSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<AntonymMatchSession> saveAntonymMatch(
    AntonymMatchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _antonymMatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<AntonymMatchSession> saveAntonymMatchTime(
    AntonymMatchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _antonymMatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardAntonymMatch(AntonymMatchSession session) =>
      _transaction((db) => _antonymMatchSessions.discard(db, session));

  @override
  Future<WordAssociationSession?> activeWordAssociation() async =>
      _wordAssociationSessions.active(await _connect());

  @override
  Future<WordAssociationSession?> latestWordAssociation() async =>
      _wordAssociationSessions.latest(await _connect());

  @override
  Future<WordAssociationSession> startWordAssociation({
    required int seed,
    required WordAssociationTier tier,
  }) => _transaction(
    (db) => _wordAssociationSessions.begin(
      db,
      (id) => WordAssociationSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<WordAssociationSession> saveWordAssociation(
    WordAssociationSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _wordAssociationSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<WordAssociationSession> saveWordAssociationTime(
    WordAssociationSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _wordAssociationSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardWordAssociation(WordAssociationSession session) =>
      _transaction((db) => _wordAssociationSessions.discard(db, session));

  @override
  Future<SentenceOrderSession?> activeSentenceOrder() async =>
      _sentenceOrderSessions.active(await _connect());

  @override
  Future<SentenceOrderSession?> latestSentenceOrder() async =>
      _sentenceOrderSessions.latest(await _connect());

  @override
  Future<SentenceOrderSession> startSentenceOrder({
    required int seed,
    required SentenceOrderTier tier,
  }) => _transaction(
    (db) => _sentenceOrderSessions.begin(
      db,
      (id) => SentenceOrderSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SentenceOrderSession> saveSentenceOrder(
    SentenceOrderSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _sentenceOrderSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SentenceOrderSession> saveSentenceOrderTime(
    SentenceOrderSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _sentenceOrderSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSentenceOrder(SentenceOrderSession session) =>
      _transaction((db) => _sentenceOrderSessions.discard(db, session));

  @override
  Future<MissingWordSession?> activeMissingWord() async =>
      _missingWordSessions.active(await _connect());

  @override
  Future<MissingWordSession?> latestMissingWord() async =>
      _missingWordSessions.latest(await _connect());

  @override
  Future<MissingWordSession> startMissingWord({
    required int seed,
    required MissingWordTier tier,
  }) => _transaction(
    (db) => _missingWordSessions.begin(
      db,
      (id) => MissingWordSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MissingWordSession> saveMissingWord(
    MissingWordSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _missingWordSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MissingWordSession> saveMissingWordTime(
    MissingWordSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _missingWordSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMissingWord(MissingWordSession session) =>
      _transaction((db) => _missingWordSessions.discard(db, session));

  @override
  Future<ReadingSprintSession?> activeReadingSprint() async =>
      _readingSprintSessions.active(await _connect());

  @override
  Future<ReadingSprintSession?> latestReadingSprint() async =>
      _readingSprintSessions.latest(await _connect());

  @override
  Future<ReadingSprintSession> startReadingSprint({
    required int seed,
    required ReadingSprintTier tier,
  }) => _transaction(
    (db) => _readingSprintSessions.begin(
      db,
      (id) => ReadingSprintSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ReadingSprintSession> saveReadingSprint(
    ReadingSprintSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _readingSprintSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ReadingSprintSession> saveReadingSprintTime(
    ReadingSprintSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _readingSprintSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardReadingSprint(ReadingSprintSession session) =>
      _transaction((db) => _readingSprintSessions.discard(db, session));

  @override
  Future<ReadingComprehensionSession?> activeReadingComprehension() async =>
      _readingComprehensionSessions.active(await _connect());

  @override
  Future<ReadingComprehensionSession?> latestReadingComprehension() async =>
      _readingComprehensionSessions.latest(await _connect());

  @override
  Future<ReadingComprehensionSession> startReadingComprehension({
    required int seed,
    required ReadingComprehensionTier tier,
  }) => _transaction(
    (db) => _readingComprehensionSessions.begin(
      db,
      (id) => ReadingComprehensionSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ReadingComprehensionSession> saveReadingComprehension(
    ReadingComprehensionSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _readingComprehensionSessions.save(
        db,
        previous,
        next,
        next.isPrefixOf,
      ),
    );
  }

  @override
  Future<ReadingComprehensionSession> saveReadingComprehensionTime(
    ReadingComprehensionSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _readingComprehensionSessions.save(
        db,
        previous,
        next,
        next.isPrefixOf,
      ),
    );
  }

  @override
  Future<void> discardReadingComprehension(
    ReadingComprehensionSession session,
  ) => _transaction((db) => _readingComprehensionSessions.discard(db, session));

  @override
  Future<VocabularyRecallSession?> activeVocabularyRecall() async =>
      _vocabularyRecallSessions.active(await _connect());

  @override
  Future<VocabularyRecallSession?> latestVocabularyRecall() async =>
      _vocabularyRecallSessions.latest(await _connect());

  @override
  Future<VocabularyRecallSession> startVocabularyRecall({
    required int seed,
    required VocabularyRecallTier tier,
  }) => _transaction(
    (db) => _vocabularyRecallSessions.begin(
      db,
      (id) => VocabularyRecallSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<VocabularyRecallSession> saveVocabularyRecall(
    VocabularyRecallSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _vocabularyRecallSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<VocabularyRecallSession> saveVocabularyRecallTime(
    VocabularyRecallSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _vocabularyRecallSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardVocabularyRecall(VocabularyRecallSession session) =>
      _transaction((db) => _vocabularyRecallSessions.discard(db, session));

  @override
  Future<SpellingChallengeSession?> activeSpellingChallenge() async =>
      _spellingChallengeSessions.active(await _connect());

  @override
  Future<SpellingChallengeSession?> latestSpellingChallenge() async =>
      _spellingChallengeSessions.latest(await _connect());

  @override
  Future<SpellingChallengeSession> startSpellingChallenge({
    required int seed,
    required SpellingChallengeTier tier,
  }) => _transaction(
    (db) => _spellingChallengeSessions.begin(
      db,
      (id) => SpellingChallengeSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SpellingChallengeSession> saveSpellingChallenge(
    SpellingChallengeSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) =>
          _spellingChallengeSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SpellingChallengeSession> saveSpellingChallengeTime(
    SpellingChallengeSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) =>
          _spellingChallengeSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSpellingChallenge(SpellingChallengeSession session) =>
      _transaction((db) => _spellingChallengeSessions.discard(db, session));

  @override
  Future<GrammarFixSession?> activeGrammarFix() async =>
      _grammarFixSessions.active(await _connect());

  @override
  Future<GrammarFixSession?> latestGrammarFix() async =>
      _grammarFixSessions.latest(await _connect());

  @override
  Future<GrammarFixSession> startGrammarFix({
    required int seed,
    required GrammarFixTier tier,
  }) => _transaction(
    (db) => _grammarFixSessions.begin(
      db,
      (id) => GrammarFixSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<GrammarFixSession> saveGrammarFix(
    GrammarFixSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _grammarFixSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<GrammarFixSession> saveGrammarFixTime(
    GrammarFixSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _grammarFixSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardGrammarFix(GrammarFixSession session) =>
      _transaction((db) => _grammarFixSessions.discard(db, session));

  @override
  Future<WordCategoriesSession?> activeWordCategories() async =>
      _wordCategoriesSessions.active(await _connect());

  @override
  Future<WordCategoriesSession?> latestWordCategories() async =>
      _wordCategoriesSessions.latest(await _connect());

  @override
  Future<WordCategoriesSession> startWordCategories({
    required int seed,
    required WordCategoriesTier tier,
  }) => _transaction(
    (db) => _wordCategoriesSessions.begin(
      db,
      (id) => WordCategoriesSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<WordCategoriesSession> saveWordCategories(
    WordCategoriesSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _wordCategoriesSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<WordCategoriesSession> saveWordCategoriesTime(
    WordCategoriesSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _wordCategoriesSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardWordCategories(WordCategoriesSession session) =>
      _transaction((db) => _wordCategoriesSessions.discard(db, session));

  @override
  Future<VerbalAnalogySession?> activeVerbalAnalogy() async =>
      _verbalAnalogySessions.active(await _connect());

  @override
  Future<VerbalAnalogySession?> latestVerbalAnalogy() async =>
      _verbalAnalogySessions.latest(await _connect());

  @override
  Future<VerbalAnalogySession> startVerbalAnalogy({
    required int seed,
    required VerbalAnalogyTier tier,
  }) => _transaction(
    (db) => _verbalAnalogySessions.begin(
      db,
      (id) => VerbalAnalogySession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<VerbalAnalogySession> saveVerbalAnalogy(
    VerbalAnalogySession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _verbalAnalogySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<VerbalAnalogySession> saveVerbalAnalogyTime(
    VerbalAnalogySession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _verbalAnalogySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardVerbalAnalogy(VerbalAnalogySession session) =>
      _transaction((db) => _verbalAnalogySessions.discard(db, session));

  @override
  Future<ContextCluesSession?> activeContextClues() async =>
      _contextCluesSessions.active(await _connect());

  @override
  Future<ContextCluesSession?> latestContextClues() async =>
      _contextCluesSessions.latest(await _connect());

  @override
  Future<ContextCluesSession> startContextClues({
    required int seed,
    required ContextCluesTier tier,
  }) => _transaction(
    (db) => _contextCluesSessions.begin(
      db,
      (id) => ContextCluesSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ContextCluesSession> saveContextClues(
    ContextCluesSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _contextCluesSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ContextCluesSession> saveContextCluesTime(
    ContextCluesSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _contextCluesSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardContextClues(ContextCluesSession session) =>
      _transaction((db) => _contextCluesSessions.discard(db, session));

  @override
  Future<WordGridSession?> activeWordGrid() async =>
      _wordGridSessions.active(await _connect());

  @override
  Future<WordGridSession?> latestWordGrid() async =>
      _wordGridSessions.latest(await _connect());

  @override
  Future<WordGridSession> startWordGrid({
    required int seed,
    required WordGridTier tier,
    required WordLanguage language,
  }) => _transaction(
    (db) => _wordGridSessions.begin(
      db,
      (id) => WordGridSession(
        id: id,
        seed: seed,
        tier: tier,
        language: language,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<WordGridSession> saveWordGrid(
    WordGridSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _wordGridSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<WordGridSession> saveWordGridTime(
    WordGridSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _wordGridSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardWordGrid(WordGridSession session) =>
      _transaction((db) => _wordGridSessions.discard(db, session));

  @override
  Future<WordGuessSession?> activeWordGuess() async =>
      _wordGuessSessions.active(await _connect());

  @override
  Future<WordGuessSession?> latestWordGuess() async =>
      _wordGuessSessions.latest(await _connect());

  @override
  Future<WordGuessSession> startWordGuess({
    required int seed,
    required WordGuessTier tier,
    required WordLanguage language,
  }) => _transaction(
    (db) => _wordGuessSessions.begin(
      db,
      (id) => WordGuessSession(
        id: id,
        seed: seed,
        tier: tier,
        language: language,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<WordGuessSession> saveWordGuess(
    WordGuessSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _wordGuessSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<WordGuessSession> saveWordGuessTime(
    WordGuessSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _wordGuessSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardWordGuess(WordGuessSession session) =>
      _transaction((db) => _wordGuessSessions.discard(db, session));

  @override
  Future<FourGroupsSession?> activeFourGroups() async =>
      _fourGroupsSessions.active(await _connect());

  @override
  Future<FourGroupsSession?> latestFourGroups() async =>
      _fourGroupsSessions.latest(await _connect());

  @override
  Future<FourGroupsSession> startFourGroups({
    required int seed,
    required FourGroupsTier tier,
    required WordLanguage language,
  }) => _transaction(
    (db) => _fourGroupsSessions.begin(
      db,
      (id) => FourGroupsSession(
        id: id,
        seed: seed,
        tier: tier,
        language: language,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<FourGroupsSession> saveFourGroups(
    FourGroupsSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _fourGroupsSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<FourGroupsSession> saveFourGroupsTime(
    FourGroupsSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _fourGroupsSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardFourGroups(FourGroupsSession session) =>
      _transaction((db) => _fourGroupsSessions.discard(db, session));

  @override
  Future<BrevitySession?> activeBrevity() async =>
      _brevitySessions.active(await _connect());

  @override
  Future<BrevitySession?> latestBrevity() async =>
      _brevitySessions.latest(await _connect());

  @override
  Future<BrevitySession> startBrevity({
    required int seed,
    required BrevityTier tier,
    required WordLanguage language,
  }) => _transaction(
    (db) => _brevitySessions.begin(
      db,
      (id) => BrevitySession(
        id: id,
        seed: seed,
        tier: tier,
        language: language,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<BrevitySession> saveBrevity(
    BrevitySession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _brevitySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<BrevitySession> saveBrevityTime(
    BrevitySession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _brevitySessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardBrevity(BrevitySession session) =>
      _transaction((db) => _brevitySessions.discard(db, session));

  @override
  Future<WordLadderSession?> activeWordLadder() async =>
      _wordLadderSessions.active(await _connect());

  @override
  Future<WordLadderSession?> latestWordLadder() async =>
      _wordLadderSessions.latest(await _connect());

  @override
  Future<WordLadderSession> startWordLadder({
    required int seed,
    required WordLadderTier tier,
    required WordLanguage language,
  }) => _transaction(
    (db) => _wordLadderSessions.begin(
      db,
      (id) => WordLadderSession(
        id: id,
        seed: seed,
        tier: tier,
        language: language,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<WordLadderSession> saveWordLadder(
    WordLadderSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _wordLadderSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<WordLadderSession> saveWordLadderTime(
    WordLadderSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _wordLadderSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardWordLadder(WordLadderSession session) =>
      _transaction((db) => _wordLadderSessions.discard(db, session));

  @override
  Future<LetterHiveSession?> activeLetterHive() async =>
      _letterHiveSessions.active(await _connect());

  @override
  Future<LetterHiveSession?> latestLetterHive() async =>
      _letterHiveSessions.latest(await _connect());

  @override
  Future<LetterHiveSession> startLetterHive({
    required int seed,
    required LetterHiveTier tier,
    required WordLanguage language,
  }) => _transaction(
    (db) => _letterHiveSessions.begin(
      db,
      (id) => LetterHiveSession(
        id: id,
        seed: seed,
        tier: tier,
        language: language,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<LetterHiveSession> saveLetterHive(
    LetterHiveSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _letterHiveSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<LetterHiveSession> saveLetterHiveTime(
    LetterHiveSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _letterHiveSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardLetterHive(LetterHiveSession session) =>
      _transaction((db) => _letterHiveSessions.discard(db, session));

  @override
  Future<MiniCrosswordSession?> activeMiniCrossword() async =>
      _miniCrosswordSessions.active(await _connect());

  @override
  Future<MiniCrosswordSession?> latestMiniCrossword() async =>
      _miniCrosswordSessions.latest(await _connect());

  @override
  Future<MiniCrosswordSession> startMiniCrossword({
    required int seed,
    required MiniCrosswordTier tier,
    required WordLanguage language,
  }) => _transaction(
    (db) => _miniCrosswordSessions.begin(
      db,
      (id) => MiniCrosswordSession(
        id: id,
        seed: seed,
        tier: tier,
        language: language,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MiniCrosswordSession> saveMiniCrossword(
    MiniCrosswordSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _miniCrosswordSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MiniCrosswordSession> saveMiniCrosswordTime(
    MiniCrosswordSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _miniCrosswordSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMiniCrossword(MiniCrosswordSession session) =>
      _transaction((db) => _miniCrosswordSessions.discard(db, session));

  @override
  Future<ThemeSearchSession?> activeThemeSearch() async =>
      _themeSearchSessions.active(await _connect());

  @override
  Future<ThemeSearchSession?> latestThemeSearch() async =>
      _themeSearchSessions.latest(await _connect());

  @override
  Future<ThemeSearchSession> startThemeSearch({
    required int seed,
    required ThemeSearchTier tier,
    required WordLanguage language,
  }) => _transaction(
    (db) => _themeSearchSessions.begin(
      db,
      (id) => ThemeSearchSession(
        id: id,
        seed: seed,
        tier: tier,
        language: language,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<ThemeSearchSession> saveThemeSearch(
    ThemeSearchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _themeSearchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ThemeSearchSession> saveThemeSearchTime(
    ThemeSearchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _themeSearchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardThemeSearch(ThemeSearchSession session) =>
      _transaction((db) => _themeSearchSessions.discard(db, session));

  @override
  Future<NonogramSession?> activeNonogram() async =>
      _nonogramSessions.active(await _connect());

  @override
  Future<NonogramSession?> latestNonogram() async =>
      _nonogramSessions.latest(await _connect());

  @override
  Future<NonogramSession> startNonogram({
    required int seed,
    required NonogramTier tier,
  }) => _transaction(
    (db) => _nonogramSessions.begin(
      db,
      (id) => NonogramSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<NonogramSession> saveNonogram(
    NonogramSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _nonogramSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<NonogramSession> saveNonogramTime(
    NonogramSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _nonogramSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardNonogram(NonogramSession session) =>
      _transaction((db) => _nonogramSessions.discard(db, session));

  @override
  Future<LogicMinesSession?> activeLogicMines() async =>
      _logicMinesSessions.active(await _connect());

  @override
  Future<LogicMinesSession?> latestLogicMines() async =>
      _logicMinesSessions.latest(await _connect());

  @override
  Future<LogicMinesSession> startLogicMines({
    required int seed,
    required LogicMinesTier tier,
  }) => _transaction(
    (db) => _logicMinesSessions.begin(
      db,
      (id) => LogicMinesSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<LogicMinesSession> saveLogicMines(
    LogicMinesSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _logicMinesSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<LogicMinesSession> saveLogicMinesTime(
    LogicMinesSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _logicMinesSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardLogicMines(LogicMinesSession session) =>
      _transaction((db) => _logicMinesSessions.discard(db, session));

  @override
  Future<TakuzuSession?> activeTakuzu() async =>
      _takuzuSessions.active(await _connect());

  @override
  Future<TakuzuSession?> latestTakuzu() async =>
      _takuzuSessions.latest(await _connect());

  @override
  Future<TakuzuSession> startTakuzu({
    required int seed,
    required TakuzuTier tier,
  }) => _transaction(
    (db) => _takuzuSessions.begin(
      db,
      (id) => TakuzuSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<TakuzuSession> saveTakuzu(
    TakuzuSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _takuzuSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<TakuzuSession> saveTakuzuTime(TakuzuSession previous, int activeMs) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _takuzuSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardTakuzu(TakuzuSession session) =>
      _transaction((db) => _takuzuSessions.discard(db, session));

  @override
  Future<FutoshikiSession?> activeFutoshiki() async =>
      _futoshikiSessions.active(await _connect());

  @override
  Future<FutoshikiSession?> latestFutoshiki() async =>
      _futoshikiSessions.latest(await _connect());

  @override
  Future<FutoshikiSession> startFutoshiki({
    required int seed,
    required FutoshikiTier tier,
  }) => _transaction(
    (db) => _futoshikiSessions.begin(
      db,
      (id) => FutoshikiSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<FutoshikiSession> saveFutoshiki(
    FutoshikiSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _futoshikiSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<FutoshikiSession> saveFutoshikiTime(
    FutoshikiSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _futoshikiSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardFutoshiki(FutoshikiSession session) =>
      _transaction((db) => _futoshikiSessions.discard(db, session));

  @override
  Future<SkyscrapersSession?> activeSkyscrapers() async =>
      _skyscrapersSessions.active(await _connect());

  @override
  Future<SkyscrapersSession?> latestSkyscrapers() async =>
      _skyscrapersSessions.latest(await _connect());

  @override
  Future<SkyscrapersSession> startSkyscrapers({
    required int seed,
    required SkyscrapersTier tier,
  }) => _transaction(
    (db) => _skyscrapersSessions.begin(
      db,
      (id) => SkyscrapersSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SkyscrapersSession> saveSkyscrapers(
    SkyscrapersSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _skyscrapersSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SkyscrapersSession> saveSkyscrapersTime(
    SkyscrapersSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _skyscrapersSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSkyscrapers(SkyscrapersSession session) =>
      _transaction((db) => _skyscrapersSessions.discard(db, session));

  @override
  Future<AkariSession?> activeAkari() async =>
      _akariSessions.active(await _connect());

  @override
  Future<AkariSession?> latestAkari() async =>
      _akariSessions.latest(await _connect());

  @override
  Future<AkariSession> startAkari({
    required int seed,
    required AkariTier tier,
  }) => _transaction(
    (db) => _akariSessions.begin(
      db,
      (id) => AkariSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<AkariSession> saveAkari(
    AkariSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _akariSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<AkariSession> saveAkariTime(AkariSession previous, int activeMs) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _akariSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardAkari(AkariSession session) =>
      _transaction((db) => _akariSessions.discard(db, session));

  @override
  Future<KenKenSession?> activeKenKen() async =>
      _kenKenSessions.active(await _connect());

  @override
  Future<KenKenSession?> latestKenKen() async =>
      _kenKenSessions.latest(await _connect());

  @override
  Future<KenKenSession> startKenKen({
    required int seed,
    required KenKenTier tier,
  }) => _transaction(
    (db) => _kenKenSessions.begin(
      db,
      (id) => KenKenSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<KenKenSession> saveKenKen(
    KenKenSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _kenKenSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<KenKenSession> saveKenKenTime(KenKenSession previous, int activeMs) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _kenKenSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardKenKen(KenKenSession session) =>
      _transaction((db) => _kenKenSessions.discard(db, session));

  @override
  Future<StarBattleSession?> activeStarBattle() async =>
      _starBattleSessions.active(await _connect());

  @override
  Future<StarBattleSession?> latestStarBattle() async =>
      _starBattleSessions.latest(await _connect());

  @override
  Future<StarBattleSession> startStarBattle({
    required int seed,
    required StarBattleTier tier,
  }) => _transaction(
    (db) => _starBattleSessions.begin(
      db,
      (id) => StarBattleSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<StarBattleSession> saveStarBattle(
    StarBattleSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _starBattleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<StarBattleSession> saveStarBattleTime(
    StarBattleSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _starBattleSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardStarBattle(StarBattleSession session) =>
      _transaction((db) => _starBattleSessions.discard(db, session));

  @override
  Future<MateInOneSession?> activeMateInOne() async =>
      _mateInOneSessions.active(await _connect());

  @override
  Future<MateInOneSession?> latestMateInOne() async =>
      _mateInOneSessions.latest(await _connect());

  @override
  Future<MateInOneSession> startMateInOne({
    required int seed,
    required MateInOneTier tier,
  }) => _transaction(
    (db) => _mateInOneSessions.begin(
      db,
      (id) => MateInOneSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MateInOneSession> saveMateInOne(
    MateInOneSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _mateInOneSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MateInOneSession> saveMateInOneTime(
    MateInOneSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _mateInOneSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMateInOne(MateInOneSession session) =>
      _transaction((db) => _mateInOneSessions.discard(db, session));

  @override
  Future<LightsOutSession?> activeLightsOut() async =>
      _lightsOutSessions.active(await _connect());

  @override
  Future<LightsOutSession?> latestLightsOut() async =>
      _lightsOutSessions.latest(await _connect());

  @override
  Future<LightsOutSession> startLightsOut({
    required int seed,
    required LightsOutTier tier,
  }) => _transaction(
    (db) => _lightsOutSessions.begin(
      db,
      (id) => LightsOutSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<LightsOutSession> saveLightsOut(
    LightsOutSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _lightsOutSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<LightsOutSession> saveLightsOutTime(
    LightsOutSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _lightsOutSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardLightsOut(LightsOutSession session) =>
      _transaction((db) => _lightsOutSessions.discard(db, session));

  @override
  Future<TileMergeSession?> activeTileMerge() async =>
      _tileMergeSessions.active(await _connect());

  @override
  Future<TileMergeSession?> latestTileMerge() async =>
      _tileMergeSessions.latest(await _connect());

  @override
  Future<TileMergeSession> startTileMerge({
    required int seed,
    required TileMergeTier tier,
  }) => _transaction(
    (db) => _tileMergeSessions.begin(
      db,
      (id) => TileMergeSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<TileMergeSession> saveTileMerge(
    TileMergeSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _tileMergeSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<TileMergeSession> saveTileMergeTime(
    TileMergeSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _tileMergeSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardTileMerge(TileMergeSession session) =>
      _transaction((db) => _tileMergeSessions.discard(db, session));

  @override
  Future<DotEstimateSession?> activeDotEstimate() async =>
      _dotEstimateSessions.active(await _connect());

  @override
  Future<DotEstimateSession?> latestDotEstimate() async =>
      _dotEstimateSessions.latest(await _connect());

  @override
  Future<DotEstimateSession> startDotEstimate({
    required int seed,
    required DotEstimateTier tier,
  }) => _transaction(
    (db) => _dotEstimateSessions.begin(
      db,
      (id) => DotEstimateSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<DotEstimateSession> saveDotEstimate(
    DotEstimateSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _dotEstimateSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<DotEstimateSession> saveDotEstimateTime(
    DotEstimateSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _dotEstimateSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardDotEstimate(DotEstimateSession session) =>
      _transaction((db) => _dotEstimateSessions.discard(db, session));

  @override
  Future<MoreOrLessSession?> activeMoreOrLess() async =>
      _moreOrLessSessions.active(await _connect());

  @override
  Future<MoreOrLessSession?> latestMoreOrLess() async =>
      _moreOrLessSessions.latest(await _connect());

  @override
  Future<MoreOrLessSession> startMoreOrLess({
    required int seed,
    required MoreOrLessTier tier,
  }) => _transaction(
    (db) => _moreOrLessSessions.begin(
      db,
      (id) => MoreOrLessSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MoreOrLessSession> saveMoreOrLess(
    MoreOrLessSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _moreOrLessSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MoreOrLessSession> saveMoreOrLessTime(
    MoreOrLessSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _moreOrLessSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMoreOrLess(MoreOrLessSession session) =>
      _transaction((db) => _moreOrLessSessions.discard(db, session));

  @override
  Future<MakeTargetSession?> activeMakeTarget() async =>
      _makeTargetSessions.active(await _connect());

  @override
  Future<MakeTargetSession?> latestMakeTarget() async =>
      _makeTargetSessions.latest(await _connect());

  @override
  Future<MakeTargetSession> startMakeTarget({
    required int seed,
    required MakeTargetTier tier,
  }) => _transaction(
    (db) => _makeTargetSessions.begin(
      db,
      (id) => MakeTargetSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<MakeTargetSession> saveMakeTarget(
    MakeTargetSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _makeTargetSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<MakeTargetSession> saveMakeTargetTime(
    MakeTargetSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _makeTargetSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardMakeTarget(MakeTargetSession session) =>
      _transaction((db) => _makeTargetSessions.discard(db, session));

  @override
  Future<PinballRecallSession?> activePinballRecall() async =>
      _pinballRecallSessions.active(await _connect());

  @override
  Future<PinballRecallSession?> latestPinballRecall() async =>
      _pinballRecallSessions.latest(await _connect());

  @override
  Future<PinballRecallSession> startPinballRecall({
    required int seed,
    required PinballRecallTier tier,
  }) => _transaction(
    (db) => _pinballRecallSessions.begin(
      db,
      (id) => PinballRecallSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<PinballRecallSession> savePinballRecall(
    PinballRecallSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _pinballRecallSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<PinballRecallSession> savePinballRecallTime(
    PinballRecallSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _pinballRecallSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardPinballRecall(PinballRecallSession session) =>
      _transaction((db) => _pinballRecallSessions.discard(db, session));

  @override
  Future<RiverWatchSession?> activeRiverWatch() async =>
      _riverWatchSessions.active(await _connect());

  @override
  Future<RiverWatchSession?> latestRiverWatch() async =>
      _riverWatchSessions.latest(await _connect());

  @override
  Future<RiverWatchSession> startRiverWatch({
    required int seed,
    required RiverWatchTier tier,
  }) => _transaction(
    (db) => _riverWatchSessions.begin(
      db,
      (id) => RiverWatchSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<RiverWatchSession> saveRiverWatch(
    RiverWatchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _riverWatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<RiverWatchSession> saveRiverWatchTime(
    RiverWatchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _riverWatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardRiverWatch(RiverWatchSession session) =>
      _transaction((db) => _riverWatchSessions.discard(db, session));

  @override
  Future<SpatialMatchSession?> activeSpatialMatch() async =>
      _spatialMatchSessions.active(await _connect());

  @override
  Future<SpatialMatchSession?> latestSpatialMatch() async =>
      _spatialMatchSessions.latest(await _connect());

  @override
  Future<SpatialMatchSession> startSpatialMatch({
    required int seed,
    required SpatialMatchTier tier,
  }) => _transaction(
    (db) => _spatialMatchSessions.begin(
      db,
      (id) => SpatialMatchSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SpatialMatchSession> saveSpatialMatch(
    SpatialMatchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _spatialMatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SpatialMatchSession> saveSpatialMatchTime(
    SpatialMatchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _spatialMatchSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSpatialMatch(SpatialMatchSession session) =>
      _transaction((db) => _spatialMatchSessions.discard(db, session));

  @override
  Future<NoRepeatSession?> activeNoRepeat() async =>
      _noRepeatSessions.active(await _connect());

  @override
  Future<NoRepeatSession?> latestNoRepeat() async =>
      _noRepeatSessions.latest(await _connect());

  @override
  Future<NoRepeatSession> startNoRepeat({
    required int seed,
    required NoRepeatTier tier,
  }) => _transaction(
    (db) => _noRepeatSessions.begin(
      db,
      (id) => NoRepeatSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<NoRepeatSession> saveNoRepeat(
    NoRepeatSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _noRepeatSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<NoRepeatSession> saveNoRepeatTime(
    NoRepeatSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _noRepeatSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardNoRepeat(NoRepeatSession session) =>
      _transaction((db) => _noRepeatSessions.discard(db, session));

  @override
  Future<DrumBeatSession?> activeDrumBeat() async =>
      _drumBeatSessions.active(await _connect());

  @override
  Future<DrumBeatSession?> latestDrumBeat() async =>
      _drumBeatSessions.latest(await _connect());

  @override
  Future<DrumBeatSession> startDrumBeat({
    required int seed,
    required DrumBeatTier tier,
  }) => _transaction(
    (db) => _drumBeatSessions.begin(
      db,
      (id) => DrumBeatSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<DrumBeatSession> saveDrumBeat(
    DrumBeatSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _drumBeatSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<DrumBeatSession> saveDrumBeatTime(
    DrumBeatSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _drumBeatSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardDrumBeat(DrumBeatSession session) =>
      _transaction((db) => _drumBeatSessions.discard(db, session));

  @override
  Future<TowerStackSession?> activeTowerStack() async =>
      _towerStackSessions.active(await _connect());

  @override
  Future<TowerStackSession?> latestTowerStack() async =>
      _towerStackSessions.latest(await _connect());

  @override
  Future<TowerStackSession> startTowerStack({
    required int seed,
    required TowerStackTier tier,
  }) => _transaction(
    (db) => _towerStackSessions.begin(
      db,
      (id) => TowerStackSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<TowerStackSession> saveTowerStack(
    TowerStackSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _towerStackSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<TowerStackSession> saveTowerStackTime(
    TowerStackSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _towerStackSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardTowerStack(TowerStackSession session) =>
      _transaction((db) => _towerStackSessions.discard(db, session));

  @override
  Future<NumberLinkSession?> activeNumberLink() async =>
      _numberLinkSessions.active(await _connect());

  @override
  Future<NumberLinkSession?> latestNumberLink() async =>
      _numberLinkSessions.latest(await _connect());

  @override
  Future<NumberLinkSession> startNumberLink({
    required int seed,
    required NumberLinkTier tier,
  }) => _transaction(
    (db) => _numberLinkSessions.begin(
      db,
      (id) => NumberLinkSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<NumberLinkSession> saveNumberLink(
    NumberLinkSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _numberLinkSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<NumberLinkSession> saveNumberLinkTime(
    NumberLinkSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _numberLinkSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardNumberLink(NumberLinkSession session) =>
      _transaction((db) => _numberLinkSessions.discard(db, session));

  @override
  Future<FlightPathSession?> activeFlightPath() async =>
      _flightPathSessions.active(await _connect());

  @override
  Future<FlightPathSession?> latestFlightPath() async =>
      _flightPathSessions.latest(await _connect());

  @override
  Future<FlightPathSession> startFlightPath({
    required int seed,
    required FlightPathTier tier,
  }) => _transaction(
    (db) => _flightPathSessions.begin(
      db,
      (id) => FlightPathSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<FlightPathSession> saveFlightPath(
    FlightPathSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _flightPathSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<FlightPathSession> saveFlightPathTime(
    FlightPathSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _flightPathSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardFlightPath(FlightPathSession session) =>
      _transaction((db) => _flightPathSessions.discard(db, session));

  @override
  Future<SoundMemorySession?> activeSoundMemory() async =>
      _soundMemories.active(await _connect());

  @override
  Future<SoundMemorySession?> latestSoundMemory() async =>
      _soundMemories.latest(await _connect());

  @override
  Future<SoundMemorySession> startSoundMemory({
    required int seed,
    required SoundMemoryTier tier,
    required SoundMemoryMode mode,
  }) => _transaction(
    (db) => _soundMemories.begin(
      db,
      (id) => SoundMemorySession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SoundMemorySession> saveSoundMemory(
    SoundMemorySession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _soundMemories.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SoundMemorySession> saveSoundMemoryTime(
    SoundMemorySession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _soundMemories.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSoundMemory(SoundMemorySession session) =>
      _transaction((db) => _soundMemories.discard(db, session));

  @override
  Future<NumberSequenceSession?> activeNumberSequence() async =>
      _numberSequences.active(await _connect());

  @override
  Future<NumberSequenceSession?> latestNumberSequence() async =>
      _numberSequences.latest(await _connect());

  @override
  Future<NumberSequenceSession> startNumberSequence({
    required int seed,
    required NumberSequenceTier tier,
  }) => _transaction(
    (db) => _numberSequences.begin(
      db,
      (id) => NumberSequenceSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<NumberSequenceSession> saveNumberSequence(
    NumberSequenceSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _numberSequences.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<NumberSequenceSession> saveNumberSequenceTime(
    NumberSequenceSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _numberSequences.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardNumberSequence(NumberSequenceSession session) =>
      _transaction((db) => _numberSequences.discard(db, session));

  @override
  Future<SudokuSession?> activeSudoku() async =>
      _sudokuSessions.active(await _connect());

  @override
  Future<SudokuSession?> latestSudoku() async =>
      _sudokuSessions.latest(await _connect());

  @override
  Future<SudokuSession> startSudoku({
    required int seed,
    required SudokuSize size,
  }) => _transaction(
    (db) => _sudokuSessions.begin(
      db,
      (id) => SudokuSession(
        id: id,
        seed: seed,
        size: size,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SudokuSession> saveSudoku(
    SudokuSession previous,
    SudokuMove move, {
    required int activeMs,
  }) {
    final next = previous.advance(
      move,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _sudokuSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SudokuSession> saveSudokuTime(SudokuSession previous, int activeMs) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _sudokuSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSudoku(SudokuSession session) =>
      _transaction((db) => _sudokuSessions.discard(db, session));

  @override
  Future<HanoiSession?> activeHanoi() async =>
      _hanoiSessions.active(await _connect());

  @override
  Future<HanoiSession?> latestHanoi() async =>
      _hanoiSessions.latest(await _connect());

  @override
  Future<HanoiSession> startHanoi({
    required int seed,
    required HanoiTier tier,
  }) => _transaction(
    (db) => _hanoiSessions.begin(
      db,
      (id) => HanoiSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<HanoiSession> saveHanoi(
    HanoiSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _hanoiSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<HanoiSession> saveHanoiTime(HanoiSession previous, int activeMs) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _hanoiSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardHanoi(HanoiSession session) =>
      _transaction((db) => _hanoiSessions.discard(db, session));

  @override
  Future<FocusTargetSession?> activeFocusTarget() async =>
      _focusTargets.active(await _connect());

  @override
  Future<FocusTargetSession?> latestFocusTarget() async =>
      _focusTargets.latest(await _connect());

  @override
  Future<FocusTargetSession> startFocusTarget({
    required int seed,
    required FocusTargetTier tier,
  }) => _transaction(
    (db) => _focusTargets.begin(
      db,
      (id) => FocusTargetSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<FocusTargetSession> saveFocusTarget(
    FocusTargetSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _focusTargets.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<FocusTargetSession> saveFocusTargetTime(
    FocusTargetSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _focusTargets.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardFocusTarget(FocusTargetSession session) =>
      _transaction((db) => _focusTargets.discard(db, session));

  @override
  Future<CardMatchSession?> activeCardMatch() async =>
      _cardMatches.active(await _connect());

  @override
  Future<CardMatchSession?> latestCardMatch() async =>
      _cardMatches.latest(await _connect());

  @override
  Future<CardMatchSession> startCardMatch({
    required int seed,
    required CardMatchTier tier,
  }) => _transaction(
    (db) => _cardMatches.begin(
      db,
      (id) => CardMatchSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<CardMatchSession> saveCardMatch(
    CardMatchSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _cardMatches.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<CardMatchSession> saveCardMatchTime(
    CardMatchSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _cardMatches.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardCardMatch(CardMatchSession session) =>
      _transaction((db) => _cardMatches.discard(db, session));

  @override
  Future<SequenceSession?> activeSequence() async =>
      _sequenceSessions.active(await _connect());

  @override
  Future<SequenceSession?> latestSequenceResult() async =>
      _sequenceSessions.latest(await _connect());

  @override
  Future<SequenceSession> startSequence({
    required int seed,
    required SequenceTier tier,
    required SequencePace pace,
  }) => _transaction(
    (db) => _sequenceSessions.begin(
      db,
      (id) => SequenceSession(
        id: id,
        seed: seed,
        tier: tier,
        pace: pace,
        history: '',
        activeMs: 0,
      ),
    ),
  );

  @override
  Future<SequenceSession> saveSequence(
    SequenceSession previous,
    String action, {
    required int activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      activeMs,
    );
    return _transaction(
      (db) => _sequenceSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<SequenceSession> saveSequenceActiveTime(
    SequenceSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _sequenceSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardSequence(SequenceSession session) =>
      _transaction((db) => _sequenceSessions.discard(db, session));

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
    bool measureActiveTime = false,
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
        activeMs: measureActiveTime ? 0 : null,
      ),
    ),
  );

  @override
  Future<LogicSession> saveLogic(
    LogicSession previous, {
    required List<int?> houses,
    required List<int?> pets,
    required bool checked,
    int? activeMs,
  }) {
    if (previous.completedMs != null) throw const LogicSessionConflict();
    final next = previous.advance(
      houses: houses,
      pets: pets,
      checked: checked,
      nowMs: DateTime.now().millisecondsSinceEpoch,
      measuredMs: activeMs,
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
  Future<LogicSession> saveLogicActiveTime(LogicSession session, int activeMs) {
    final next = session.withActiveTime(activeMs);
    return _transaction(
      (db) => _logicSessions.save(
        db,
        session,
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
    bool measureActiveTime = false,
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
        activeMs: measureActiveTime ? 0 : null,
      ),
    ),
  );

  @override
  Future<ColorSession> saveColor(
    ColorSession session,
    ColorInk? choice, {
    required Duration? elapsed,
    required bool timingEligible,
    int? activeMs,
  }) {
    final next = session.advance(
      choice,
      elapsed: elapsed,
      timingEligible: timingEligible,
      nowMs: DateTime.now().millisecondsSinceEpoch,
      measuredMs: activeMs,
    );
    return _transaction(
      (db) => _colorSessions.save(db, session, next, next.isPrefixOf),
    );
  }

  @override
  Future<ColorSession> saveColorActiveTime(ColorSession session, int activeMs) {
    final next = session.withActiveTime(activeMs);
    return _transaction(
      (db) => _colorSessions.save(db, session, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardColor(ColorSession session) =>
      _transaction((db) => _colorSessions.discard(db, session));

  @override
  Future<AdditionSession?> activeAddition() async =>
      _additionSessions.active(await _connect());

  @override
  Future<AdditionSession?> latestAdditionResult() async =>
      _additionSessions.latest(await _connect());

  @override
  Future<List<AdditionSession>> recentAdditionResults({
    required int limit,
  }) async => _additionSessions.recentCompleted(await _connect(), limit: limit);

  @override
  Future<AdditionSession> startAddition({
    required int seed,
    required AdditionTier tier,
    bool measureActiveTime = false,
  }) => _transaction(
    (db) => _additionSessions.begin(
      db,
      (id) => AdditionSession(
        id: id,
        seed: seed,
        tier: tier,
        answers: const [],
        activeMs: measureActiveTime ? 0 : null,
      ),
    ),
  );

  @override
  Future<AdditionSession> saveAddition(
    AdditionSession previous,
    int? response, {
    int? activeMs,
  }) {
    final next = previous.advance(
      response,
      DateTime.now().millisecondsSinceEpoch,
      measuredMs: activeMs,
    );
    return _transaction(
      (db) => _additionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<AdditionSession> saveAdditionActiveTime(
    AdditionSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _additionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardAddition(AdditionSession session) =>
      _transaction((db) => _additionSessions.discard(db, session));

  @override
  Future<RotationSession?> activeRotation() async =>
      _rotationSessions.active(await _connect());

  @override
  Future<RotationSession?> latestRotationResult() async =>
      _rotationSessions.latest(await _connect());

  @override
  Future<RotationSession> startRotation({
    required int seed,
    required RotationTier tier,
    bool measureActiveTime = false,
  }) => _transaction(
    (db) => _rotationSessions.begin(
      db,
      (id) => RotationSession(
        id: id,
        seed: seed,
        tier: tier,
        selections: const [],
        activeMs: measureActiveTime ? 0 : null,
      ),
    ),
  );

  @override
  Future<RotationSession> saveRotation(
    RotationSession previous,
    int selection, {
    int? activeMs,
  }) {
    final next = previous.advance(
      selection,
      DateTime.now().millisecondsSinceEpoch,
      measuredMs: activeMs,
    );
    return _transaction(
      (db) => _rotationSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<RotationSession> saveRotationActiveTime(
    RotationSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _rotationSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardRotation(RotationSession session) =>
      _transaction((db) => _rotationSessions.discard(db, session));

  @override
  Future<ReactionSession?> activeReaction() async =>
      _reactionSessions.active(await _connect());

  @override
  Future<ReactionSession?> latestReactionResult() async =>
      _reactionSessions.latest(await _connect());

  @override
  Future<ReactionSession> startReaction({
    required int seed,
    required ReactionTier tier,
    bool measureActiveTime = false,
  }) => _transaction(
    (db) => _reactionSessions.begin(
      db,
      (id) => ReactionSession(
        id: id,
        seed: seed,
        tier: tier,
        trials: const [],
        activeMs: measureActiveTime ? 0 : null,
      ),
    ),
  );

  @override
  Future<ReactionSession> saveReaction(
    ReactionSession previous,
    ReactionResult result, {
    int? activeMs,
  }) {
    final next = previous.advance(
      result,
      DateTime.now().millisecondsSinceEpoch,
      measuredMs: activeMs,
    );
    return _transaction(
      (db) => _reactionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<ReactionSession> saveReactionActiveTime(
    ReactionSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _reactionSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardReaction(ReactionSession session) =>
      _transaction((db) => _reactionSessions.discard(db, session));

  @override
  Future<WordSession?> activeWords() async =>
      _wordSessions.active(await _connect());

  @override
  Future<WordSession?> latestWordsResult() async =>
      _wordSessions.latest(await _connect());

  @override
  Future<WordSession> startWords({
    required int seed,
    required WordTier tier,
    required WordLanguage language,
    bool measureActiveTime = false,
  }) => _transaction(
    (db) => _wordSessions.begin(
      db,
      (id) => WordSession(
        id: id,
        seed: seed,
        tier: tier,
        language: language,
        rounds: const [],
        draft: const [],
        activeMs: measureActiveTime ? 0 : null,
      ),
    ),
  );

  @override
  Future<WordSession> saveWords(
    WordSession previous, {
    String? word,
    int? activeMs,
  }) {
    final next = previous.advance(
      word,
      DateTime.now().millisecondsSinceEpoch,
      measuredMs: activeMs,
    );
    return _transaction(
      (db) => _wordSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<WordSession> saveWordsActiveTime(WordSession previous, int activeMs) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _wordSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardWords(WordSession session) =>
      _transaction((db) => _wordSessions.discard(db, session));

  @override
  Future<WaterSession?> activeWater() async =>
      _waterSessions.active(await _connect());

  @override
  Future<WaterSession?> latestWaterResult() async =>
      _waterSessions.latest(await _connect());

  @override
  Future<WaterSession> startWater({
    required int seed,
    required WaterTier tier,
    bool measureActiveTime = false,
  }) => _transaction(
    (db) => _waterSessions.begin(
      db,
      (id) => WaterSession.start(
        id: id,
        seed: seed,
        tier: tier,
        measureActiveTime: measureActiveTime,
      ),
    ),
  );

  @override
  Future<WaterSession> saveWater(
    WaterSession previous,
    WaterAction action, {
    int? activeMs,
  }) {
    final next = previous.advance(
      action,
      DateTime.now().millisecondsSinceEpoch,
      measuredMs: activeMs,
    );
    return _transaction(
      (db) => _waterSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<WaterSession> saveWaterActiveTime(
    WaterSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _waterSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardWater(WaterSession session) =>
      _transaction((db) => _waterSessions.discard(db, session));

  @override
  Future<PatternSession?> activePattern() async =>
      _patternSessions.active(await _connect());

  @override
  Future<PatternSession?> latestPatternResult() async =>
      _patternSessions.latest(await _connect());

  @override
  Future<PatternSession> startPattern({
    required int seed,
    required PatternTier tier,
    bool measureActiveTime = false,
  }) => _transaction(
    (db) => _patternSessions.begin(
      db,
      (id) => PatternSession(
        id: id,
        seed: seed,
        tier: tier,
        selections: const [],
        activeMs: measureActiveTime ? 0 : null,
      ),
    ),
  );

  @override
  Future<PatternSession> savePattern(
    PatternSession previous,
    int selection, {
    int? activeMs,
  }) {
    final next = previous.advance(
      selection,
      DateTime.now().millisecondsSinceEpoch,
      measuredMs: activeMs,
    );
    return _transaction(
      (db) => _patternSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<PatternSession> savePatternActiveTime(
    PatternSession previous,
    int activeMs,
  ) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _patternSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardPattern(PatternSession session) =>
      _transaction((db) => _patternSessions.discard(db, session));

  @override
  Future<DualSession?> activeDual() async =>
      _dualSessions.active(await _connect());

  @override
  Future<DualSession?> latestDualResult() async =>
      _dualSessions.latest(await _connect());

  @override
  Future<DualSession> startDual({
    required int seed,
    required DualTier tier,
    required bool timed,
    bool measureActiveTime = false,
  }) => _transaction(
    (db) => _dualSessions.begin(
      db,
      (id) => DualSession(
        id: id,
        seed: seed,
        tier: tier,
        timed: timed,
        rounds: const [],
        activeMs: measureActiveTime ? 0 : null,
      ),
    ),
  );

  @override
  Future<DualSession> saveDual(
    DualSession previous,
    DualResult result, {
    int? activeMs,
  }) {
    final next = previous.advance(
      result,
      DateTime.now().millisecondsSinceEpoch,
      measuredMs: activeMs,
    );
    return _transaction(
      (db) => _dualSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<DualSession> saveDualActiveTime(DualSession previous, int activeMs) {
    final next = previous.withActiveTime(activeMs);
    return _transaction(
      (db) => _dualSessions.save(db, previous, next, next.isPrefixOf),
    );
  }

  @override
  Future<void> discardDual(DualSession session) =>
      _transaction((db) => _dualSessions.discard(db, session));
}
