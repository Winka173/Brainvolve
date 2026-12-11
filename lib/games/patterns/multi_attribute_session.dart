import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'multi_attribute_rules.dart';

abstract interface class MultiAttributeStore {
  Future<MultiAttributeSession?> activeMultiAttribute();
  Future<MultiAttributeSession?> latestMultiAttribute();
  Future<MultiAttributeSession> startMultiAttribute({
    required int seed,
    required MultiAttributeTier tier,
  });
  Future<MultiAttributeSession> saveMultiAttribute(
    MultiAttributeSession previous,
    String action, {
    required int activeMs,
  });
  Future<MultiAttributeSession> saveMultiAttributeTime(
    MultiAttributeSession previous,
    int activeMs,
  );
  Future<void> discardMultiAttribute(MultiAttributeSession session);
}

final class MultiAttributeConflict implements Exception {
  const MultiAttributeConflict();
}

final class MultiAttributeSession
    implements
        OrderedReferenceSession<MultiAttributeSession>,
        RoundCheckpoint<MultiAttributeRun> {
  MultiAttributeSession({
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
        seed > MultiAttributeDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException(
        'Invalid Multi-Attribute Pattern checkpoint.',
      );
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

  factory MultiAttributeSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = MultiAttributeTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != MultiAttributeDeck.gameId ||
        row['generatorVersion'] != MultiAttributeDeck.generatorVersion ||
        row['scoreVersion'] != MultiAttributeRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException(
        'Unsupported Multi-Attribute Pattern checkpoint.',
      );
    }
    return MultiAttributeSession(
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
  final MultiAttributeTier tier;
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
  MultiAttributeRun replay() {
    final run = MultiAttributeRun(MultiAttributeDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Multi-Attribute Pattern action history.',
        );
      }
    }
    return run;
  }

  MultiAttributeSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const MultiAttributeConflict();
    return MultiAttributeSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  MultiAttributeSession withActiveTime(int measuredMs) => MultiAttributeSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const MultiAttributeConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(MultiAttributeSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': MultiAttributeDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': MultiAttributeDeck.generatorVersion,
    'scoreVersion': MultiAttributeRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
