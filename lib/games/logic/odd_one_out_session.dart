import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'odd_one_out_rules.dart';

abstract interface class OddOneOutStore {
  Future<OddOneOutSession?> activeOddOneOut();
  Future<OddOneOutSession?> latestOddOneOut();
  Future<OddOneOutSession> startOddOneOut({
    required int seed,
    required OddOneOutTier tier,
  });
  Future<OddOneOutSession> saveOddOneOut(
    OddOneOutSession previous,
    String action, {
    required int activeMs,
  });
  Future<OddOneOutSession> saveOddOneOutTime(
    OddOneOutSession previous,
    int activeMs,
  );
  Future<void> discardOddOneOut(OddOneOutSession session);
}

final class OddOneOutConflict implements Exception {
  const OddOneOutConflict();
}

final class OddOneOutSession
    implements
        OrderedReferenceSession<OddOneOutSession>,
        RoundCheckpoint<OddOneOutRun> {
  OddOneOutSession({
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
        seed > OddOneOutDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Odd One Out checkpoint.');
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

  factory OddOneOutSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = OddOneOutTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != OddOneOutDeck.gameId ||
        row['generatorVersion'] != OddOneOutDeck.generatorVersion ||
        row['scoreVersion'] != OddOneOutRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Odd One Out checkpoint.');
    }
    return OddOneOutSession(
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
  final OddOneOutTier tier;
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
  OddOneOutRun replay() {
    final run = OddOneOutRun(OddOneOutDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Odd One Out action history.');
      }
    }
    return run;
  }

  OddOneOutSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const OddOneOutConflict();
    return OddOneOutSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  OddOneOutSession withActiveTime(int measuredMs) => OddOneOutSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const OddOneOutConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(OddOneOutSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': OddOneOutDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': OddOneOutDeck.generatorVersion,
    'scoreVersion': OddOneOutRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
