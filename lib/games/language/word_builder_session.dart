import '../framework/active_training_clock.dart';
import '../framework/reference_session.dart';
import 'word_builder_rules.dart';

abstract interface class WordSessionStore {
  Future<WordSession?> activeWords();
  Future<WordSession?> latestWordsResult();
  Future<WordSession> startWords({
    required int seed,
    required WordTier tier,
    required WordLanguage language,
    bool measureActiveTime = false,
  });
  Future<WordSession> saveWords(
    WordSession previous, {
    String? word,
    int? activeMs,
  });
  Future<WordSession> saveWordsActiveTime(WordSession previous, int activeMs);
  Future<void> discardWords(WordSession session);
}

final class WordSessionConflict implements Exception {
  const WordSessionConflict();
}

final class WordSession
    implements OrderedReferenceSession<WordSession>, MeasuredReferenceSession {
  WordSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.language,
    required Iterable<List<String>> rounds,
    required Iterable<String> draft,
    this.completedMs,
    this.activeMs,
  }) : rounds = List.unmodifiable(rounds.map(List<String>.unmodifiable)),
       draft = List.unmodifiable(draft) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > WordBoard.maxSeed ||
        this.rounds.length > tier.rounds ||
        (activeMs != null &&
            (activeMs! < 0 ||
                activeMs! > ActiveTrainingClock.maxMilliseconds)) ||
        (this.rounds.length == tier.rounds) != (completion != null) ||
        (completion != null &&
            (completion < 0 ||
                completion > 253402300799999 ||
                this.draft.isNotEmpty))) {
      throw const FormatException('Invalid Word Builder session.');
    }
    final trays = [...this.rounds, if (completion == null) this.draft];
    for (final (index, words) in trays.indexed) {
      if (!WordBoard.acceptsAll(
        seed: WordBoard.roundSeed(seed, index),
        tier: tier,
        language: language,
        words: words,
      )) {
        throw const FormatException('Invalid saved words.');
      }
    }
  }

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'language',
    'revision',
    'generatorVersion',
    'lexiconVersion',
    'scoreVersion',
    'rounds',
    'draft',
    'completedMs',
  };

  factory WordSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = WordTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final language = WordLanguage.values
        .where((language) => language.name == row['language'])
        .firstOrNull;
    final revision = row['revision'];
    final rounds = row['rounds'];
    final completion = row['completedMs'];
    final hasActiveTime = row.containsKey('activeMs');
    final activeMs = row['activeMs'];
    if (row.length != _fields.length + (hasActiveTime ? 1 : 0) ||
        !_fields.every(row.containsKey) ||
        (hasActiveTime && activeMs is! int) ||
        row['game'] != WordBoard.gameId ||
        row['generatorVersion'] != WordBoard.generatorVersion ||
        row['lexiconVersion'] != WordBoard.lexiconVersion ||
        row['scoreVersion'] != WordRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        language == null ||
        revision is! int ||
        rounds is! List ||
        rounds.length > tier.rounds ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Word Builder session.');
    }
    final session = WordSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      rounds: rounds.map((words) => _decodeTray(words, tier.goal)),
      draft: _decodeTray(row['draft'], tier.goal),
      completedMs: completion as int?,
      activeMs: activeMs as int?,
    );
    if (session.revision != revision) {
      throw const FormatException('Inconsistent Word Builder revision.');
    }
    return session;
  }

  static List<String> _decodeTray(Object? raw, int goal) {
    if (raw is! List ||
        raw.length > goal ||
        raw.any((item) => item is! String || item.isEmpty || item.length > 8)) {
      throw const FormatException('Malformed Word Builder tray.');
    }
    return raw.cast<String>();
  }

  @override
  final String id;
  final int seed;
  final WordTier tier;
  final WordLanguage language;
  final List<List<String>> rounds;
  final List<String> draft;
  @override
  final int? completedMs;
  @override
  final int? activeMs;
  int get found => rounds.fold(0, (sum, tray) => sum + tray.length);
  int get points => (100 * found / (tier.rounds * tier.goal)).round();
  @override
  int get revision => rounds.length + found + draft.length;

  late final WordBoard board = WordBoard.generate(
    seed: WordBoard.roundSeed(seed, rounds.length),
    tier: tier,
    language: language,
  );

  WordSession advance(String? word, int nowMs, {int? measuredMs}) {
    if (completedMs != null) throw const WordSessionConflict();
    return WordSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      rounds: word == null ? [...rounds, draft] : rounds,
      draft: word == null ? const [] : [...draft, word],
      completedMs: word == null && rounds.length + 1 == tier.rounds
          ? nowMs
          : null,
      activeMs: measuredMs == null ? activeMs : _checkedTime(measuredMs),
    );
  }

  WordSession withActiveTime(int measuredMs) {
    if (completedMs != null) throw const WordSessionConflict();
    return WordSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      rounds: rounds,
      draft: draft,
      activeMs: _checkedTime(measuredMs),
    );
  }

  int _checkedTime(int measuredMs) {
    final baseline = activeMs;
    if (baseline == null || measuredMs < baseline) {
      throw const WordSessionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(WordSession other) {
    if (id != other.id ||
        seed != other.seed ||
        tier != other.tier ||
        language != other.language ||
        rounds.length > other.rounds.length) {
      return false;
    }
    for (final (index, tray) in rounds.indexed) {
      final otherTray = other.rounds[index];
      if (tray.length != otherTray.length || !_startsWith(otherTray, tray)) {
        return false;
      }
    }
    final next = other.rounds.length == rounds.length
        ? other.draft
        : other.rounds[rounds.length];
    return _startsWith(next, draft);
  }

  static bool _startsWith(List<String> words, List<String> prefix) {
    if (words.length < prefix.length) return false;
    for (final (index, word) in prefix.indexed) {
      if (words[index] != word) return false;
    }
    return true;
  }

  @override
  Map<String, Object?> toRow() => {
    'game': WordBoard.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'language': language.name,
    'revision': revision,
    'generatorVersion': WordBoard.generatorVersion,
    'lexiconVersion': WordBoard.lexiconVersion,
    'scoreVersion': WordRun.scoreVersion,
    'rounds': rounds,
    'draft': draft,
    'completedMs': completedMs,
    'activeMs': ?activeMs,
  };
}
