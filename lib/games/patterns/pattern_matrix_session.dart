import '../framework/active_training_clock.dart';
import '../framework/reference_session.dart';
import 'pattern_matrix_rules.dart';

abstract interface class PatternSessionStore {
  Future<PatternSession?> activePattern();
  Future<PatternSession?> latestPatternResult();
  Future<PatternSession> startPattern({
    required int seed,
    required PatternTier tier,
    bool measureActiveTime = false,
  });
  Future<PatternSession> savePattern(
    PatternSession previous,
    int selection, {
    int? activeMs,
  });
  Future<PatternSession> savePatternActiveTime(
    PatternSession previous,
    int activeMs,
  );
  Future<void> discardPattern(PatternSession session);
}

final class PatternSessionConflict implements Exception {
  const PatternSessionConflict();
}

final class PatternSession
    implements
        OrderedReferenceSession<PatternSession>,
        MeasuredReferenceSession {
  PatternSession({
    required this.id,
    required this.seed,
    required this.tier,
    required Iterable<int> selections,
    this.completedMs,
    this.activeMs,
  }) : selections = List.unmodifiable(selections) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > PatternPuzzle.maxSeed ||
        revision > tier.rounds ||
        (activeMs != null &&
            (activeMs! < 0 ||
                activeMs! > ActiveTrainingClock.maxMilliseconds)) ||
        (revision == tier.rounds) != (completion != null) ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        this.selections.any(
          (value) => value < 0 || value >= PatternPuzzle.optionCount,
        )) {
      throw const FormatException('Invalid Pattern Matrix session.');
    }
  }

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'revision',
    'generatorVersion',
    'scoreVersion',
    'selections',
    'completedMs',
  };

  factory PatternSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = PatternTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final revision = row['revision'];
    final selections = row['selections'];
    final completion = row['completedMs'];
    final hasActiveTime = row.containsKey('activeMs');
    final activeMs = row['activeMs'];
    if (row.length != _fields.length + (hasActiveTime ? 1 : 0) ||
        !_fields.every(row.containsKey) ||
        (hasActiveTime && activeMs is! int) ||
        row['game'] != PatternPuzzle.gameId ||
        row['generatorVersion'] != PatternPuzzle.generatorVersion ||
        row['scoreVersion'] != PatternRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        revision is! int ||
        selections is! List ||
        revision != selections.length ||
        revision > tier.rounds ||
        selections.any((choice) => choice is! int) ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Pattern Matrix session.');
    }
    return PatternSession(
      id: id,
      seed: seed,
      tier: tier,
      selections: selections.cast<int>(),
      completedMs: completion as int?,
      activeMs: activeMs as int?,
    );
  }

  @override
  final String id;
  final int seed;
  final PatternTier tier;
  final List<int> selections;
  @override
  final int? completedMs;
  @override
  final int? activeMs;
  @override
  int get revision => selections.length;

  PatternRun replay() {
    final run = PatternRun(seed: seed, tier: tier);
    for (final selection in selections) {
      run.submit(selection);
    }
    return run;
  }

  PatternSession advance(int selection, int completedAtMs, {int? measuredMs}) {
    if (completedMs != null) throw const PatternSessionConflict();
    return PatternSession(
      id: id,
      seed: seed,
      tier: tier,
      selections: [...selections, selection],
      completedMs: revision + 1 == tier.rounds ? completedAtMs : null,
      activeMs: measuredMs == null ? activeMs : _checkedTime(measuredMs),
    );
  }

  PatternSession withActiveTime(int measuredMs) {
    if (completedMs != null) throw const PatternSessionConflict();
    return PatternSession(
      id: id,
      seed: seed,
      tier: tier,
      selections: selections,
      activeMs: _checkedTime(measuredMs),
    );
  }

  int _checkedTime(int measuredMs) {
    final baseline = activeMs;
    if (baseline == null || measuredMs < baseline) {
      throw const PatternSessionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(PatternSession other) {
    if (id != other.id ||
        seed != other.seed ||
        tier != other.tier ||
        revision > other.revision) {
      return false;
    }
    for (var index = 0; index < revision; index++) {
      if (selections[index] != other.selections[index]) return false;
    }
    return true;
  }

  @override
  Map<String, Object?> toRow() => {
    'game': PatternPuzzle.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'revision': revision,
    'generatorVersion': PatternPuzzle.generatorVersion,
    'scoreVersion': PatternRun.scoreVersion,
    'selections': selections,
    'completedMs': completedMs,
    'activeMs': ?activeMs,
  };
}
