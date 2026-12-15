import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'four_groups_rules.dart';
import 'word_builder_rules.dart';

abstract interface class FourGroupsStore {
  Future<FourGroupsSession?> activeFourGroups();
  Future<FourGroupsSession?> latestFourGroups();
  Future<FourGroupsSession> startFourGroups({
    required int seed,
    required FourGroupsTier tier,
    required WordLanguage language,
  });
  Future<FourGroupsSession> saveFourGroups(
    FourGroupsSession previous,
    String action, {
    required int activeMs,
  });
  Future<FourGroupsSession> saveFourGroupsTime(
    FourGroupsSession previous,
    int activeMs,
  );
  Future<void> discardFourGroups(FourGroupsSession session);
}

final class FourGroupsConflict implements Exception {
  const FourGroupsConflict();
}

final class FourGroupsSession
    implements
        OrderedReferenceSession<FourGroupsSession>,
        RoundCheckpoint<FourGroupsRun> {
  FourGroupsSession({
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
        seed > FourGroupsDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Four Groups checkpoint.');
    }
  }

  // Toggling is unbounded in principle; this cap keeps snapshots small and
  // is far above the ~70 actions a full Advanced run needs.
  static const maxActions = 900;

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

  factory FourGroupsSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = FourGroupsTier.values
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
        row['game'] != FourGroupsDeck.gameId ||
        row['generatorVersion'] != FourGroupsDeck.generatorVersion ||
        row['scoreVersion'] != FourGroupsRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        language == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Four Groups checkpoint.');
    }
    return FourGroupsSession(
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
  final FourGroupsTier tier;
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
  FourGroupsRun replay() {
    final run = FourGroupsRun(
      FourGroupsDeck(seed: seed, tier: tier, language: language),
      tier.mistakes,
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Four Groups action history.');
      }
    }
    return run;
  }

  FourGroupsSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const FourGroupsConflict();
    return FourGroupsSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  FourGroupsSession withActiveTime(int measuredMs) => FourGroupsSession(
    id: id,
    seed: seed,
    tier: tier,
    language: language,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const FourGroupsConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(FourGroupsSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      language == other.language &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': FourGroupsDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'language': language.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': FourGroupsDeck.generatorVersion,
    'scoreVersion': FourGroupsRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
