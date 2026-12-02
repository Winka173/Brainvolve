import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'color_recall_rules.dart';

abstract interface class ColorRecallStore {
  Future<ColorRecallSession?> activeColorRecall();
  Future<ColorRecallSession?> latestColorRecall();
  Future<ColorRecallSession> startColorRecall({
    required int seed,
    required ColorRecallTier tier,
  });
  Future<ColorRecallSession> saveColorRecall(
    ColorRecallSession previous,
    String action, {
    required int activeMs,
  });
  Future<ColorRecallSession> saveColorRecallTime(
    ColorRecallSession previous,
    int activeMs,
  );
  Future<void> discardColorRecall(ColorRecallSession session);
}

final class ColorRecallConflict implements Exception {
  const ColorRecallConflict();
}

final class ColorRecallSession
    implements
        OrderedReferenceSession<ColorRecallSession>,
        RoundCheckpoint<ColorRecallRun> {
  ColorRecallSession({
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
        seed > ColorRecallDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Color Recall checkpoint.');
    }
  }

  static const maxActions = 1024;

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

  factory ColorRecallSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ColorRecallTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ColorRecallDeck.gameId ||
        row['generatorVersion'] != ColorRecallDeck.generatorVersion ||
        row['scoreVersion'] != ColorRecallRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Color Recall checkpoint.');
    }
    return ColorRecallSession(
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
  final ColorRecallTier tier;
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
  ColorRecallRun replay() {
    final run = ColorRecallRun(ColorRecallDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Color Recall action history.');
      }
    }
    return run;
  }

  ColorRecallSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const ColorRecallConflict();
    return ColorRecallSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ColorRecallSession withActiveTime(int measuredMs) => ColorRecallSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ColorRecallConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ColorRecallSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ColorRecallDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ColorRecallDeck.generatorVersion,
    'scoreVersion': ColorRecallRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
