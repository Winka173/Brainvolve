import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'color_pattern_rules.dart';

abstract interface class ColorPatternStore {
  Future<ColorPatternSession?> activeColorPattern();
  Future<ColorPatternSession?> latestColorPattern();
  Future<ColorPatternSession> startColorPattern({
    required int seed,
    required ColorPatternTier tier,
  });
  Future<ColorPatternSession> saveColorPattern(
    ColorPatternSession previous,
    String action, {
    required int activeMs,
  });
  Future<ColorPatternSession> saveColorPatternTime(
    ColorPatternSession previous,
    int activeMs,
  );
  Future<void> discardColorPattern(ColorPatternSession session);
}

final class ColorPatternConflict implements Exception {
  const ColorPatternConflict();
}

final class ColorPatternSession
    implements
        OrderedReferenceSession<ColorPatternSession>,
        RoundCheckpoint<ColorPatternRun> {
  ColorPatternSession({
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
        seed > ColorPatternDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Color Pattern checkpoint.');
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

  factory ColorPatternSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ColorPatternTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ColorPatternDeck.gameId ||
        row['generatorVersion'] != ColorPatternDeck.generatorVersion ||
        row['scoreVersion'] != ColorPatternRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Color Pattern checkpoint.');
    }
    return ColorPatternSession(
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
  final ColorPatternTier tier;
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
  ColorPatternRun replay() {
    final run = ColorPatternRun(ColorPatternDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Color Pattern action history.');
      }
    }
    return run;
  }

  ColorPatternSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const ColorPatternConflict();
    return ColorPatternSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ColorPatternSession withActiveTime(int measuredMs) => ColorPatternSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ColorPatternConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ColorPatternSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ColorPatternDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ColorPatternDeck.generatorVersion,
    'scoreVersion': ColorPatternRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
