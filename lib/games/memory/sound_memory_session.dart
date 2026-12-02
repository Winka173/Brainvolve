import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'sound_memory_rules.dart';

abstract interface class SoundMemoryStore {
  Future<SoundMemorySession?> activeSoundMemory();
  Future<SoundMemorySession?> latestSoundMemory();
  Future<SoundMemorySession> startSoundMemory({
    required int seed,
    required SoundMemoryTier tier,
    required SoundMemoryMode mode,
  });
  Future<SoundMemorySession> saveSoundMemory(
    SoundMemorySession previous,
    String action, {
    required int activeMs,
  });
  Future<SoundMemorySession> saveSoundMemoryTime(
    SoundMemorySession previous,
    int activeMs,
  );
  Future<void> discardSoundMemory(SoundMemorySession session);
}

final class SoundMemoryConflict implements Exception {
  const SoundMemoryConflict();
}

final class SoundMemorySession
    implements
        OrderedReferenceSession<SoundMemorySession>,
        RoundCheckpoint<SoundMemoryRun> {
  SoundMemorySession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.mode,
    required this.actions,
    required this.activeMs,
    this.completedMs,
  }) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > SoundMemoryDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Sound Memory checkpoint.');
    }
  }

  static const maxActions = 1024;

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'mode',
    'actions',
    'revision',
    'generatorVersion',
    'scoreVersion',
    'activeMs',
    'completedMs',
  };

  factory SoundMemorySession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SoundMemoryTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final mode = SoundMemoryMode.values
        .where((mode) => mode.name == row['mode'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SoundMemoryDeck.gameId ||
        row['generatorVersion'] != SoundMemoryDeck.generatorVersion ||
        row['scoreVersion'] != SoundMemoryRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        mode == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Sound Memory checkpoint.');
    }
    return SoundMemorySession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: actions,
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  @override
  final int seed;
  final SoundMemoryTier tier;
  final SoundMemoryMode mode;
  @override
  int get tierIndex => tier.index;
  final String actions;
  @override
  final int activeMs;
  @override
  final int? completedMs;
  @override
  int get revision => actions.length;
  @override
  bool get canEdit => completedMs == null && revision < maxActions;

  @override
  SoundMemoryRun replay() {
    final run = SoundMemoryRun(
      SoundMemoryDeck(seed: seed, tier: tier, mode: mode),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Sound Memory action history.');
      }
    }
    return run;
  }

  SoundMemorySession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const SoundMemoryConflict();
    return SoundMemorySession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  SoundMemorySession withActiveTime(int measuredMs) => SoundMemorySession(
    id: id,
    seed: seed,
    tier: tier,
    mode: mode,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SoundMemoryConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SoundMemorySession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      mode == other.mode &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SoundMemoryDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'mode': mode.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SoundMemoryDeck.generatorVersion,
    'scoreVersion': SoundMemoryRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
