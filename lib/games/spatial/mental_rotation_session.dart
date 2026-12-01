import '../framework/reference_session.dart';
import 'mental_rotation_rules.dart';

abstract interface class RotationSessionStore {
  Future<RotationSession?> activeRotation();
  Future<RotationSession?> latestRotationResult();
  Future<RotationSession> startRotation({
    required int seed,
    required RotationTier tier,
  });
  Future<RotationSession> saveRotation(RotationSession previous, int selection);
  Future<void> discardRotation(RotationSession session);
}

final class RotationSessionConflict implements Exception {
  const RotationSessionConflict();
}

final class RotationSession
    implements OrderedReferenceSession<RotationSession> {
  RotationSession({
    required this.id,
    required this.seed,
    required this.tier,
    required Iterable<int> selections,
    this.completedMs,
  }) : selections = List.unmodifiable(selections) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > RotationPuzzle.maxSeed ||
        revision > tier.rounds ||
        (revision == tier.rounds) != (completion != null) ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        this.selections.any((value) => value < 0 || value >= tier.options)) {
      throw const FormatException('Invalid Mental Rotation session.');
    }
  }

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'revision',
    'generatorVersion',
    'scoreVersion',
    'selections',
    'completedMs',
  };

  factory RotationSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = RotationTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final revision = row['revision'];
    final selections = row['selections'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !row.keys.every(_fields.contains) ||
        row['game'] != RotationPuzzle.gameId ||
        row['generatorVersion'] != RotationPuzzle.generatorVersion ||
        row['scoreVersion'] != RotationRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        revision is! int ||
        selections is! List ||
        revision != selections.length ||
        revision > tier.rounds ||
        selections.any((choice) => choice is! int) ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Mental Rotation session.');
    }
    return RotationSession(
      id: id,
      seed: seed,
      tier: tier,
      selections: selections.cast<int>(),
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  final int seed;
  final RotationTier tier;
  final List<int> selections;
  @override
  final int? completedMs;
  @override
  int get revision => selections.length;

  RotationRun replay() {
    final run = RotationRun(seed: seed, tier: tier);
    for (final selection in selections) {
      run.submit(selection);
    }
    return run;
  }

  RotationSession advance(int selection, int completedAtMs) {
    if (completedMs != null) throw const RotationSessionConflict();
    return RotationSession(
      id: id,
      seed: seed,
      tier: tier,
      selections: [...selections, selection],
      completedMs: revision + 1 == tier.rounds ? completedAtMs : null,
    );
  }

  @override
  bool isPrefixOf(RotationSession other) {
    if (id != other.id ||
        seed != other.seed ||
        tier != other.tier ||
        revision > other.revision) {
      return false;
    }
    for (var index = 0; index < revision; index++) {
      if (selections[index] != other.selections[index]) return false;
    }
    return true;
  }

  @override
  Map<String, Object?> toRow() => {
    'game': RotationPuzzle.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'revision': revision,
    'generatorVersion': RotationPuzzle.generatorVersion,
    'scoreVersion': RotationRun.scoreVersion,
    'selections': selections,
    'completedMs': completedMs,
  };
}
