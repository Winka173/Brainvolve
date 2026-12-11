import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'hidden_rule_rules.dart';

abstract interface class HiddenRuleStore {
  Future<HiddenRuleSession?> activeHiddenRule();
  Future<HiddenRuleSession?> latestHiddenRule();
  Future<HiddenRuleSession> startHiddenRule({
    required int seed,
    required HiddenRuleTier tier,
  });
  Future<HiddenRuleSession> saveHiddenRule(
    HiddenRuleSession previous,
    String action, {
    required int activeMs,
  });
  Future<HiddenRuleSession> saveHiddenRuleTime(
    HiddenRuleSession previous,
    int activeMs,
  );
  Future<void> discardHiddenRule(HiddenRuleSession session);
}

final class HiddenRuleConflict implements Exception {
  const HiddenRuleConflict();
}

final class HiddenRuleSession
    implements
        OrderedReferenceSession<HiddenRuleSession>,
        RoundCheckpoint<HiddenRuleRun> {
  HiddenRuleSession({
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
        seed > HiddenRuleDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Hidden Rule checkpoint.');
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

  factory HiddenRuleSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = HiddenRuleTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != HiddenRuleDeck.gameId ||
        row['generatorVersion'] != HiddenRuleDeck.generatorVersion ||
        row['scoreVersion'] != HiddenRuleRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Hidden Rule checkpoint.');
    }
    return HiddenRuleSession(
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
  final HiddenRuleTier tier;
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
  HiddenRuleRun replay() {
    final run = HiddenRuleRun(HiddenRuleDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Hidden Rule action history.');
      }
    }
    return run;
  }

  HiddenRuleSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const HiddenRuleConflict();
    return HiddenRuleSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  HiddenRuleSession withActiveTime(int measuredMs) => HiddenRuleSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const HiddenRuleConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(HiddenRuleSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': HiddenRuleDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': HiddenRuleDeck.generatorVersion,
    'scoreVersion': HiddenRuleRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
