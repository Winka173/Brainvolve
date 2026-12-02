import '../framework/active_training_clock.dart';
import '../framework/reference_session.dart';
import 'color_conflict_rules.dart';

abstract interface class ColorSessionStore {
  Future<ColorSession?> activeColor();
  Future<ColorSession?> latestColorResult();
  Future<ColorSession> startColor({
    required int seed,
    required ColorConflictTier tier,
    required bool timed,
    required bool shapeCue,
    bool measureActiveTime = false,
  });
  Future<ColorSession> saveColor(
    ColorSession session,
    ColorInk? choice, {
    required Duration? elapsed,
    required bool timingEligible,
    int? activeMs,
  });
  Future<ColorSession> saveColorActiveTime(ColorSession session, int activeMs);
  Future<void> discardColor(ColorSession session);
}

final class ColorSessionConflict implements Exception {
  const ColorSessionConflict();
}

typedef ColorResponse = ({ColorInk? choice, int? elapsedUs, bool eligible});

final class ColorSession
    implements OrderedReferenceSession<ColorSession>, MeasuredReferenceSession {
  ColorSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.timed,
    required this.shapeCue,
    required Iterable<ColorResponse> responses,
    this.completedMs,
    this.activeMs,
  }) : responses = List.unmodifiable(responses) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > ColorConflictDeck.maxSeed ||
        revision > tier.rounds ||
        (activeMs != null &&
            (activeMs! < 0 ||
                activeMs! > ActiveTrainingClock.maxMilliseconds)) ||
        (revision == tier.rounds) != (completion != null) ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999))) {
      throw const FormatException('Invalid Color Conflict session.');
    }
    for (final response in this.responses) {
      if (!_valid(response)) {
        throw const FormatException('Invalid Color Conflict response.');
      }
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
    'timed',
    'shapeCue',
    'responses',
    'completedMs',
  };

  factory ColorSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final revision = row['revision'];
    final seed = row['seed'];
    final tier = ColorConflictTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final timed = row['timed'];
    final shapeCue = row['shapeCue'];
    final responses = row['responses'];
    final completion = row['completedMs'];
    final hasActiveTime = row.containsKey('activeMs');
    final activeMs = row['activeMs'];
    if (row.length != _fields.length + (hasActiveTime ? 1 : 0) ||
        !_fields.every(row.containsKey) ||
        (hasActiveTime && activeMs is! int) ||
        row['game'] != ColorConflictDeck.gameId ||
        row['generatorVersion'] != ColorConflictDeck.generatorVersion ||
        row['scoreVersion'] != ColorConflictRun.scoreVersion ||
        id is! String ||
        revision is! int ||
        seed is! int ||
        tier == null ||
        timed is! bool ||
        shapeCue is! bool ||
        responses is! List ||
        revision != responses.length ||
        revision > tier.rounds ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Color Conflict session.');
    }
    return ColorSession(
      id: id,
      seed: seed,
      tier: tier,
      timed: timed,
      shapeCue: shapeCue,
      responses: responses.map(_decodeResponse),
      completedMs: completion as int?,
      activeMs: activeMs as int?,
    );
  }

  @override
  final String id;
  final int seed;
  final ColorConflictTier tier;
  final bool timed;
  final bool shapeCue;
  final List<ColorResponse> responses;
  @override
  final int? completedMs;
  @override
  final int? activeMs;
  @override
  int get revision => responses.length;

  static ColorResponse _decodeResponse(Object? record) {
    if (record is! List || record.length != 3) {
      throw const FormatException('Malformed Color Conflict response.');
    }
    final name = record[0];
    final elapsed = record[1];
    final eligible = record[2];
    final color = ColorInk.values.where((ink) => ink.name == name).firstOrNull;
    if ((name != null && color == null) ||
        (elapsed != null && elapsed is! int) ||
        eligible is! bool) {
      throw const FormatException('Malformed Color Conflict response.');
    }
    return (choice: color, elapsedUs: elapsed as int?, eligible: eligible);
  }

  bool _valid(ColorResponse response) {
    final color = response.choice;
    final elapsed = response.elapsedUs;
    if (color != null && color.index >= tier.paletteSize) return false;
    if (!timed) return elapsed == null && color != null && !response.eligible;
    if (elapsed == null || elapsed < 0) return false;
    final deadline = tier.deadline.inMicroseconds;
    return color == null
        ? elapsed == deadline && !response.eligible
        : elapsed < deadline;
  }

  ColorConflictRun replay() {
    final run = ColorConflictRun(
      ColorConflictDeck.generate(seed: seed, tier: tier),
      timed: timed,
    );
    for (final record in responses) {
      final elapsed = record.elapsedUs;
      run.submit(
        record.choice,
        elapsed: elapsed == null ? null : Duration(microseconds: elapsed),
        timingEligible: record.eligible,
      );
    }
    return run;
  }

  ColorSession advance(
    ColorInk? choice, {
    required Duration? elapsed,
    required bool timingEligible,
    required int nowMs,
    int? measuredMs,
  }) {
    if (completedMs != null) throw const ColorSessionConflict();
    if (choice != null && choice.index >= tier.paletteSize) {
      throw const FormatException(
        'Color Conflict response is outside the palette.',
      );
    }
    final timeout = elapsed != null && elapsed >= tier.deadline;
    final record = (
      choice: timeout ? null : choice,
      elapsedUs: timeout
          ? tier.deadline.inMicroseconds
          : elapsed?.inMicroseconds,
      eligible: timed && !timeout && timingEligible,
    );
    return ColorSession(
      id: id,
      seed: seed,
      tier: tier,
      timed: timed,
      shapeCue: shapeCue,
      responses: [...responses, record],
      completedMs: revision + 1 == tier.rounds ? nowMs : null,
      activeMs: measuredMs == null ? activeMs : _checkedTime(measuredMs),
    );
  }

  ColorSession withActiveTime(int measuredMs) {
    if (completedMs != null) throw const ColorSessionConflict();
    return ColorSession(
      id: id,
      seed: seed,
      tier: tier,
      timed: timed,
      shapeCue: shapeCue,
      responses: responses,
      activeMs: _checkedTime(measuredMs),
    );
  }

  int _checkedTime(int measuredMs) {
    final baseline = activeMs;
    if (baseline == null || measuredMs < baseline) {
      throw const ColorSessionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ColorSession other) {
    if (id != other.id ||
        seed != other.seed ||
        tier != other.tier ||
        timed != other.timed ||
        shapeCue != other.shapeCue ||
        revision > other.revision) {
      return false;
    }
    for (var index = 0; index < revision; index++) {
      if (responses[index] != other.responses[index]) return false;
    }
    return true;
  }

  @override
  Map<String, Object?> toRow() => {
    'game': ColorConflictDeck.gameId,
    'id': id,
    'revision': revision,
    'seed': seed,
    'tier': tier.name,
    'generatorVersion': ColorConflictDeck.generatorVersion,
    'scoreVersion': ColorConflictRun.scoreVersion,
    'timed': timed,
    'shapeCue': shapeCue,
    'responses': [
      for (final response in responses)
        [response.choice?.name, response.elapsedUs, response.eligible],
    ],
    'completedMs': completedMs,
    'activeMs': ?activeMs,
  };
}
