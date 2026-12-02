import '../framework/active_training_clock.dart';
import '../framework/reference_session.dart';
import 'logic_grid_rules.dart';

abstract interface class LogicSessionStore {
  Future<LogicSession?> activeLogic();
  Future<LogicSession?> latestLogicResult();
  Future<LogicSession> startLogic({
    required int seed,
    required LogicTier tier,
    bool measureActiveTime = false,
  });
  Future<LogicSession> saveLogic(
    LogicSession previous, {
    required List<int?> houses,
    required List<int?> pets,
    required bool checked,
    int? activeMs,
  });
  Future<LogicSession> saveLogicActiveTime(LogicSession session, int activeMs);
  Future<void> discardLogic(LogicSession session);
}

final class LogicSessionConflict implements Exception {
  const LogicSessionConflict();
}

final class LogicSession implements MeasuredReferenceSession {
  LogicSession({
    required this.id,
    required this.revision,
    required this.seed,
    required this.tier,
    required List<int?> houses,
    required List<int?> pets,
    required this.checked,
    this.completedMs,
    this.activeMs,
  }) : houses = List.unmodifiable(houses),
       pets = List.unmodifiable(pets) {
    if (!_id.hasMatch(id) ||
        revision < 0 ||
        revision > 2147483647 ||
        seed < 1 ||
        seed > LogicPuzzle.maxSeed ||
        (activeMs != null &&
            (activeMs! < 0 ||
                activeMs! > ActiveTrainingClock.maxMilliseconds)) ||
        !_validChoices(this.houses, tier.count) ||
        !_validChoices(this.pets, tier.count) ||
        (revision == 0 &&
            (checked ||
                this.houses.any(_selected) ||
                this.pets.any(_selected))) ||
        (checked && (_hasEmpty(this.houses) || _hasEmpty(this.pets)))) {
      throw const FormatException('Invalid Logic Grid session.');
    }
    final completed = completedMs;
    if ((score?.solved ?? false) != (completed != null) ||
        (completed != null && (completed < 0 || completed > 253402300799999))) {
      throw const FormatException('Invalid Logic Grid completion.');
    }
  }

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'revision',
    'seed',
    'tier',
    'generatorVersion',
    'scoreVersion',
    'houses',
    'pets',
    'checked',
    'completedMs',
  };

  factory LogicSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final revision = row['revision'];
    final seed = row['seed'];
    final tier = LogicTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final houses = _choices(row['houses']);
    final pets = _choices(row['pets']);
    final checked = row['checked'];
    final completedMs = row['completedMs'];
    final hasActiveTime = row.containsKey('activeMs');
    final activeMs = row['activeMs'];
    if (row.length != _fields.length + (hasActiveTime ? 1 : 0) ||
        !_fields.every(row.containsKey) ||
        (hasActiveTime && activeMs is! int) ||
        row['game'] != LogicPuzzle.gameId ||
        row['generatorVersion'] != LogicPuzzle.generatorVersion ||
        row['scoreVersion'] != LogicPuzzle.scoreVersion ||
        id is! String ||
        revision is! int ||
        seed is! int ||
        tier == null ||
        checked is! bool ||
        (completedMs != null && completedMs is! int)) {
      throw const FormatException('Unsupported Logic Grid session.');
    }
    return LogicSession(
      id: id,
      revision: revision,
      seed: seed,
      tier: tier,
      houses: houses,
      pets: pets,
      checked: checked,
      completedMs: completedMs as int?,
      activeMs: activeMs as int?,
    );
  }

  @override
  final String id;
  @override
  final int revision;
  final int seed;
  final LogicTier tier;
  final List<int?> houses;
  final List<int?> pets;
  final bool checked;
  @override
  final int? completedMs;
  @override
  final int? activeMs;

  late final LogicScore? score = checked
      ? LogicPuzzle.gradeSeeded(
          seed: seed,
          tier: tier,
          answer: LogicPlacement(
            houses: houses.cast<int>(),
            pets: pets.cast<int>(),
          ),
        )
      : null;

  LogicSession advance({
    required List<int?> houses,
    required List<int?> pets,
    required bool checked,
    required int nowMs,
    int? measuredMs,
  }) {
    int? finished;
    if (checked &&
        !_hasEmpty(houses) &&
        !_hasEmpty(pets) &&
        _validChoices(houses, tier.count) &&
        _validChoices(pets, tier.count)) {
      final score = LogicPuzzle.gradeSeeded(
        seed: seed,
        tier: tier,
        answer: LogicPlacement(
          houses: houses.cast<int>(),
          pets: pets.cast<int>(),
        ),
      );
      if (score.solved) finished = nowMs;
    }
    return LogicSession(
      id: id,
      seed: seed,
      tier: tier,
      revision: revision + 1,
      houses: houses,
      pets: pets,
      checked: checked,
      completedMs: finished,
      activeMs: measuredMs == null ? activeMs : _checkedTime(measuredMs),
    );
  }

  LogicSession withActiveTime(int measuredMs) {
    if (completedMs != null) throw const LogicSessionConflict();
    return LogicSession(
      id: id,
      revision: revision,
      seed: seed,
      tier: tier,
      houses: houses,
      pets: pets,
      checked: checked,
      activeMs: _checkedTime(measuredMs),
    );
  }

  int _checkedTime(int measuredMs) {
    final baseline = activeMs;
    if (baseline == null || measuredMs < baseline) {
      throw const LogicSessionConflict();
    }
    return measuredMs;
  }

  @override
  Map<String, Object?> toRow() => {
    'game': LogicPuzzle.gameId,
    'id': id,
    'revision': revision,
    'seed': seed,
    'tier': tier.name,
    'generatorVersion': LogicPuzzle.generatorVersion,
    'scoreVersion': LogicPuzzle.scoreVersion,
    'houses': houses,
    'pets': pets,
    'checked': checked,
    'completedMs': completedMs,
    'activeMs': ?activeMs,
  };

  bool sameAssignments(LogicSession other) =>
      _equalChoices(houses, other.houses) && _equalChoices(pets, other.pets);

  static bool _equalChoices(List<int?> first, List<int?> second) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) return false;
    }
    return true;
  }

  static List<int?> _choices(Object? value) {
    if (value is! List ||
        value.length > 4 ||
        value.any((item) => item != null && item is! int)) {
      throw const FormatException('Invalid Logic Grid selections.');
    }
    return value.cast<int?>();
  }

  static bool _hasEmpty(List<int?> values) => values.contains(null);
  static bool _selected(int? value) => value != null;

  static bool _validChoices(List<int?> values, int count) {
    if (values.length != count) return false;
    final used = <int>{};
    return values.whereType<int>().every(
      (value) => value >= 0 && value < count && used.add(value),
    );
  }
}
