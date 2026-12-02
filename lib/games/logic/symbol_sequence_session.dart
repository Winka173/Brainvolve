import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'symbol_sequence_rules.dart';

abstract interface class SymbolSequenceStore {
  Future<SymbolSequenceSession?> activeSymbolSequence();
  Future<SymbolSequenceSession?> latestSymbolSequence();
  Future<SymbolSequenceSession> startSymbolSequence({
    required int seed,
    required SymbolSequenceTier tier,
  });
  Future<SymbolSequenceSession> saveSymbolSequence(
    SymbolSequenceSession previous,
    String action, {
    required int activeMs,
  });
  Future<SymbolSequenceSession> saveSymbolSequenceTime(
    SymbolSequenceSession previous,
    int activeMs,
  );
  Future<void> discardSymbolSequence(SymbolSequenceSession session);
}

final class SymbolSequenceConflict implements Exception {
  const SymbolSequenceConflict();
}

final class SymbolSequenceSession
    implements
        OrderedReferenceSession<SymbolSequenceSession>,
        RoundCheckpoint<SymbolSequenceRun> {
  SymbolSequenceSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.actions,
    required this.activeMs,
    this.completedMs,
  }) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > SymbolSequenceDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Symbol Sequence checkpoint.');
    }
  }

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'actions',
    'revision',
    'generatorVersion',
    'scoreVersion',
    'activeMs',
    'completedMs',
  };

  factory SymbolSequenceSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SymbolSequenceTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SymbolSequenceDeck.gameId ||
        row['generatorVersion'] != SymbolSequenceDeck.generatorVersion ||
        row['scoreVersion'] != SymbolSequenceRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Symbol Sequence checkpoint.');
    }
    return SymbolSequenceSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions,
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  @override
  final int seed;
  final SymbolSequenceTier tier;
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
  bool get canEdit => completedMs == null;

  @override
  SymbolSequenceRun replay() {
    final run = SymbolSequenceRun(SymbolSequenceDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Symbol Sequence action history.');
      }
    }
    return run;
  }

  SymbolSequenceSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const SymbolSequenceConflict();
    return SymbolSequenceSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  SymbolSequenceSession withActiveTime(int measuredMs) => SymbolSequenceSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SymbolSequenceConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SymbolSequenceSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SymbolSequenceDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SymbolSequenceDeck.generatorVersion,
    'scoreVersion': SymbolSequenceRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
