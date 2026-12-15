import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'brevity_rules.dart';
import 'word_builder_rules.dart';

abstract interface class BrevityStore {
  Future<BrevitySession?> activeBrevity();
  Future<BrevitySession?> latestBrevity();
  Future<BrevitySession> startBrevity({
    required int seed,
    required BrevityTier tier,
    required WordLanguage language,
  });
  Future<BrevitySession> saveBrevity(
    BrevitySession previous,
    String action, {
    required int activeMs,
  });
  Future<BrevitySession> saveBrevityTime(BrevitySession previous, int activeMs);
  Future<void> discardBrevity(BrevitySession session);
}

final class BrevityConflict implements Exception {
  const BrevityConflict();
}

final class BrevitySession
    implements
        OrderedReferenceSession<BrevitySession>,
        RoundCheckpoint<BrevityRun> {
  BrevitySession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.language,
    required this.actions,
    required this.activeMs,
    this.completedMs,
  }) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > BrevityDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Brevity checkpoint.');
    }
  }

  // One pick and one advance per sentence.
  static const maxActions = 20;

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'language',
    'actions',
    'revision',
    'generatorVersion',
    'scoreVersion',
    'activeMs',
    'completedMs',
  };

  factory BrevitySession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = BrevityTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final language = WordLanguage.values
        .where((language) => language.name == row['language'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != BrevityDeck.gameId ||
        row['generatorVersion'] != BrevityDeck.generatorVersion ||
        row['scoreVersion'] != BrevityRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        language == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Brevity checkpoint.');
    }
    return BrevitySession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      actions: actions,
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  @override
  final int seed;
  final BrevityTier tier;
  final WordLanguage language;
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
  BrevityRun replay() {
    final run = BrevityRun(
      BrevityDeck(seed: seed, tier: tier, language: language),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Brevity action history.');
      }
    }
    return run;
  }

  BrevitySession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const BrevityConflict();
    return BrevitySession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  BrevitySession withActiveTime(int measuredMs) => BrevitySession(
    id: id,
    seed: seed,
    tier: tier,
    language: language,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const BrevityConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(BrevitySession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      language == other.language &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': BrevityDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'language': language.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': BrevityDeck.generatorVersion,
    'scoreVersion': BrevityRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
