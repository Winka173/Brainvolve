import '../framework/active_training_clock.dart';
import '../framework/reference_session.dart';
import 'quick_addition_rules.dart';

abstract interface class AdditionSessionStore {
  Future<AdditionSession?> activeAddition();
  Future<AdditionSession?> latestAdditionResult();
  Future<List<AdditionSession>> recentAdditionResults({required int limit});
  Future<AdditionSession> startAddition({
    required int seed,
    required AdditionTier tier,
  });
  Future<AdditionSession> saveAddition(AdditionSession previous, int? response);
  Future<void> discardAddition(AdditionSession session);
}

abstract interface class AdditionTrainingSessionStore
    implements AdditionSessionStore {
  @override
  Future<AdditionSession> startAddition({
    required int seed,
    required AdditionTier tier,
    bool measureActiveTime = false,
  });
  @override
  Future<AdditionSession> saveAddition(
    AdditionSession previous,
    int? response, {
    int? activeMs,
  });
  Future<AdditionSession> saveAdditionActiveTime(
    AdditionSession previous,
    int activeMs,
  );
}

abstract final class AdditionAssessment {
  static const version = 1;
  static const tier = AdditionTier.starter;

  static AdditionSession decode(Map<String, dynamic> row) {
    final session = AdditionSession.decode(row);
    if (session.tier != tier || session.activeMs != null) {
      throw const FormatException(
        'Unsupported arithmetic assessment checkpoint.',
      );
    }
    return session;
  }
}

final class AdditionSessionConflict implements Exception {
  const AdditionSessionConflict();
}

final class AdditionSession
    implements
        OrderedReferenceSession<AdditionSession>,
        MeasuredReferenceSession {
  AdditionSession({
    required this.id,
    required this.seed,
    required this.tier,
    required Iterable<int?> answers,
    this.completedMs,
    this.activeMs,
  }) : answers = List.unmodifiable(answers) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > AdditionDeck.maxSeed ||
        revision > tier.rounds ||
        (activeMs != null &&
            (activeMs! < 0 ||
                activeMs! > ActiveTrainingClock.maxMilliseconds)) ||
        (revision == tier.rounds) != (completion != null) ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        this.answers.any(
          (answer) => answer != null && (answer < 0 || answer > 9999),
        )) {
      throw const FormatException('Invalid Quick Addition session.');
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
    'answers',
    'completedMs',
  };

  factory AdditionSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = AdditionTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final revision = row['revision'];
    final answers = row['answers'];
    final completion = row['completedMs'];
    final hasActiveTime = row.containsKey('activeMs');
    final activeMs = row['activeMs'];
    if (row.length != _fields.length + (hasActiveTime ? 1 : 0) ||
        !_fields.every(row.containsKey) ||
        (hasActiveTime && activeMs is! int) ||
        row['game'] != AdditionDeck.gameId ||
        row['generatorVersion'] != AdditionDeck.generatorVersion ||
        row['scoreVersion'] != AdditionRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        revision is! int ||
        answers is! List ||
        revision != answers.length ||
        revision > tier.rounds ||
        answers.any((answer) => answer != null && answer is! int) ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Quick Addition session.');
    }
    return AdditionSession(
      id: id,
      seed: seed,
      tier: tier,
      answers: answers.cast<int?>(),
      completedMs: completion as int?,
      activeMs: activeMs as int?,
    );
  }

  @override
  final String id;
  final int seed;
  final AdditionTier tier;
  final List<int?> answers;
  @override
  final int? completedMs;
  @override
  final int? activeMs;
  @override
  int get revision => answers.length;

  AdditionRun replay() {
    final run = AdditionRun(AdditionDeck.generate(seed: seed, tier: tier));
    for (final answer in answers) {
      run.record(answer);
    }
    return run;
  }

  int _checkedTime(int measuredMs) {
    final baseline = activeMs;
    if (baseline == null || measuredMs < baseline) {
      throw const AdditionSessionConflict();
    }
    return measuredMs;
  }

  AdditionSession withActiveTime(int measuredMs) {
    if (completedMs != null) throw const AdditionSessionConflict();
    return AdditionSession(
      id: id,
      seed: seed,
      tier: tier,
      answers: answers,
      activeMs: _checkedTime(measuredMs),
    );
  }

  AdditionSession advance(int? answer, int nowMs, {int? measuredMs}) {
    if (completedMs != null) throw const AdditionSessionConflict();
    return AdditionSession(
      id: id,
      seed: seed,
      tier: tier,
      answers: [...answers, answer],
      completedMs: revision + 1 == tier.rounds ? nowMs : null,
      activeMs: measuredMs == null ? activeMs : _checkedTime(measuredMs),
    );
  }

  @override
  bool isPrefixOf(AdditionSession other) {
    if (id != other.id ||
        seed != other.seed ||
        tier != other.tier ||
        revision > other.revision) {
      return false;
    }
    for (var index = 0; index < revision; index++) {
      if (answers[index] != other.answers[index]) return false;
    }
    return true;
  }

  @override
  Map<String, Object?> toRow() => {
    'game': AdditionDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'revision': revision,
    'generatorVersion': AdditionDeck.generatorVersion,
    'scoreVersion': AdditionRun.scoreVersion,
    'answers': answers,
    'completedMs': completedMs,
    'activeMs': ?activeMs,
  };
}
