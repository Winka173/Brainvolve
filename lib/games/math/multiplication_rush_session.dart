import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'multiplication_rush_rules.dart';

abstract interface class MultiplicationStore {
  Future<MultiplicationSession?> activeMultiplication();
  Future<MultiplicationSession?> latestMultiplication();
  Future<MultiplicationSession> startMultiplication({
    required int seed,
    required MultiplicationTier tier,
  });
  Future<MultiplicationSession> saveMultiplication(
    MultiplicationSession previous,
    String action, {
    required int activeMs,
  });
  Future<MultiplicationSession> saveMultiplicationTime(
    MultiplicationSession previous,
    int activeMs,
  );
  Future<void> discardMultiplication(MultiplicationSession session);
}

final class MultiplicationConflict implements Exception {
  const MultiplicationConflict();
}

final class MultiplicationSession
    implements
        OrderedReferenceSession<MultiplicationSession>,
        RoundCheckpoint<MultiplicationRun> {
  MultiplicationSession({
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
        seed > MultiplicationDeck.maxSeed ||
        actions.length > 6 * (2 * tier.rounds - 1) ||
        (actions.isNotEmpty && !actions.endsWith('|')) ||
        revision > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Multiplication Rush checkpoint.');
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

  factory MultiplicationSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = MultiplicationTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != MultiplicationDeck.gameId ||
        row['generatorVersion'] != MultiplicationDeck.generatorVersion ||
        row['scoreVersion'] != MultiplicationRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != _revision(actions) ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException(
        'Unsupported Multiplication Rush checkpoint.',
      );
    }
    return MultiplicationSession(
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
  final MultiplicationTier tier;
  @override
  int get tierIndex => tier.index;
  final String actions;
  @override
  final int activeMs;
  @override
  final int? completedMs;
  @override
  int get revision => _revision(actions);

  static int _revision(String actions) => '|'.allMatches(actions).length;
  @override
  bool get canEdit => completedMs == null;

  @override
  MultiplicationRun replay() {
    final run = MultiplicationRun(MultiplicationDeck(seed: seed, tier: tier));
    for (final action in actions.split('|').take(revision)) {
      if (!run.apply(action)) {
        throw const FormatException(
          'Invalid Multiplication Rush action history.',
        );
      }
    }
    return run;
  }

  MultiplicationSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const MultiplicationConflict();
    return MultiplicationSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: '$actions$action|',
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  MultiplicationSession withActiveTime(int measuredMs) => MultiplicationSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const MultiplicationConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(MultiplicationSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': MultiplicationDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': MultiplicationDeck.generatorVersion,
    'scoreVersion': MultiplicationRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
