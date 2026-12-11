import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'isometric_builder_rules.dart';

abstract interface class IsometricBuilderStore {
  Future<IsometricBuilderSession?> activeIsometricBuilder();
  Future<IsometricBuilderSession?> latestIsometricBuilder();
  Future<IsometricBuilderSession> startIsometricBuilder({
    required int seed,
    required IsometricBuilderTier tier,
  });
  Future<IsometricBuilderSession> saveIsometricBuilder(
    IsometricBuilderSession previous,
    String action, {
    required int activeMs,
  });
  Future<IsometricBuilderSession> saveIsometricBuilderTime(
    IsometricBuilderSession previous,
    int activeMs,
  );
  Future<void> discardIsometricBuilder(IsometricBuilderSession session);
}

final class IsometricBuilderConflict implements Exception {
  const IsometricBuilderConflict();
}

final class IsometricBuilderSession
    implements
        OrderedReferenceSession<IsometricBuilderSession>,
        RoundCheckpoint<IsometricBuilderRun> {
  IsometricBuilderSession({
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
        seed > IsometricBuilderDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Isometric Builder checkpoint.');
    }
  }

  /// Each model allows the edit budget, a check and an advance.
  static int maxActions(IsometricBuilderTier tier) =>
      tier.rounds * (IsometricBuilderRun.editLimit + 2) - 1;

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

  factory IsometricBuilderSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = IsometricBuilderTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != IsometricBuilderDeck.gameId ||
        row['generatorVersion'] != IsometricBuilderDeck.generatorVersion ||
        row['scoreVersion'] != IsometricBuilderRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Isometric Builder checkpoint.');
    }
    return IsometricBuilderSession(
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
  final IsometricBuilderTier tier;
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
  IsometricBuilderRun replay() {
    final run = IsometricBuilderRun(
      IsometricBuilderDeck(seed: seed, tier: tier),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Isometric Builder action history.',
        );
      }
    }
    return run;
  }

  IsometricBuilderSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const IsometricBuilderConflict();
    return IsometricBuilderSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  IsometricBuilderSession withActiveTime(int measuredMs) =>
      IsometricBuilderSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const IsometricBuilderConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(IsometricBuilderSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': IsometricBuilderDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': IsometricBuilderDeck.generatorVersion,
    'scoreVersion': IsometricBuilderRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
