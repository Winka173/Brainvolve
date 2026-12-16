import 'package:characters/characters.dart';

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../language/word_builder_rules.dart';

enum WordRecallTier {
  starter(4, 4, 1, 0),
  standard(5, 6, 2, 1),
  advanced(6, 8, 4, 2);

  const WordRecallTier(
    this.rounds,
    this.words,
    this.delaySeconds,
    this.similarPairs,
  );

  final int rounds;
  final int words;
  final int delaySeconds;
  final int similarPairs;
}

final class WordRecallDeck {
  WordRecallDeck({
    required int seed,
    required WordRecallTier tier,
    required this.language,
  }) : delay = Duration(seconds: tier.delaySeconds),
       rounds = _generate(seed, tier, language);

  WordRecallDeck.practice(this.language)
    : delay = const Duration(seconds: 1),
      rounds = switch (language) {
        WordLanguage.english => const [
          ['leaf', 'boat', 'stone'],
        ],
        WordLanguage.vietnamese => const [
          ['lúa', 'mèo', 'thuyền'],
        ],
        _ => [
          _generate(
            1,
            WordRecallTier.values.first,
            language,
          ).first.take(3).toList(),
        ],
      };

  static const gameId = 'MEM15';
  // Version 1 uses the Word Builder v1 lexicon. Keep these prompts stable
  // when expanding that lexicon so existing recall checkpoints replay.
  static const generatorVersion = 2;
  static const maxSeed = SeededRandom.maxSeed;

  final WordLanguage language;
  final Duration delay;
  final List<List<String>> rounds;

  static List<List<String>> _generate(
    int seed,
    WordRecallTier tier,
    WordLanguage language,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final bank =
        switch (language) {
            WordLanguage.english ||
            WordLanguage.vietnamese => WordBoard.lexicon(language),
            _ => WordBoard.commonWords(language),
          }.where((word) {
            final length = word.characters.length;
            return language.compact
                ? length >= 2 && length <= 4
                : length >= 3 && length <= 6;
          }).toList()
          ..sort();
    random.shuffle(bank);
    return List<List<String>>.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _draw(tier, random, bank),
    ]);
  }

  static List<String> _draw(
    WordRecallTier tier,
    SeededRandom random,
    List<String> bank,
  ) {
    final available = <String, List<String>>{};
    for (final word in bank) {
      (available[word.characters.first] ??= []).add(word);
    }
    final words = [
      for (final group
          in available.values
              .where((group) => group.length >= 2)
              .take(tier.similarPairs))
        ...group.take(2),
    ];
    if (words.length != 2 * tier.similarPairs) {
      throw StateError('Word Recall ran out of distinct initial-letter pairs.');
    }
    bank.removeWhere(words.contains);
    words.addAll(bank.take(tier.words - words.length));
    bank.removeWhere(words.contains);
    random.shuffle(words);
    return List.unmodifiable(words);
  }
}

/// Vietnamese keyboard layouts can emit the same letter as one or more code
/// points. Preserve each accent while accepting both input representations.
class RecallSpelling {
  static const _tone = ['', '\u0300', '\u0301', '\u0309', '\u0303', '\u0323'];
  static const _families = {
    'a': 'aàáảãạ',
    'a\u0306': 'ăằắẳẵặ',
    'a\u0302': 'âầấẩẫậ',
    'e': 'eèéẻẽẹ',
    'e\u0302': 'êềếểễệ',
    'i': 'iìíỉĩị',
    'o': 'oòóỏõọ',
    'o\u0302': 'ôồốổỗộ',
    'o\u031b': 'ơờớởỡợ',
    'u': 'uùúủũụ',
    'u\u031b': 'ưừứửữự',
    'y': 'yỳýỷỹỵ',
  };
  static final _decomposed = {
    for (final entry in _families.entries)
      for (final (index, form) in entry.value.characters.indexed)
        form: entry.key + _tone[index],
  };
  static final _validVowels = _decomposed.values.map(_sortMarks).toSet();
  static final _letter = RegExp(r'^[a-zđ]$');
  static final _englishWord = RegExp(r'^[a-z]+$');

  /// Letters and combining marks of any script, without spaces or digits.
  static final _anyWord = RegExp(r'^[\p{L}\p{M}]+$', unicode: true);

  static String? clean(String input, WordLanguage language) {
    final word = input.trim().toLowerCase();
    if (word.isEmpty || word.length > 32 || word.characters.length > 8) {
      return null;
    }
    if (language == WordLanguage.english) {
      return _englishWord.hasMatch(word) ? word : null;
    }
    if (language != WordLanguage.vietnamese) {
      return _anyWord.hasMatch(word) ? word : null;
    }
    for (final grapheme in word.characters) {
      final letter = _sortMarks(_decompose(grapheme));
      if (!_letter.hasMatch(letter) && !_validVowels.contains(letter)) {
        return null;
      }
    }
    return word;
  }

  static String key(String word, WordLanguage language) {
    if (language != WordLanguage.vietnamese) return word;
    return word.characters
        .map((grapheme) => _sortMarks(_decompose(grapheme)))
        .join();
  }

  static String _decompose(String grapheme) =>
      (_decomposed[grapheme[0]] ?? grapheme[0]) + grapheme.substring(1);

  static String _sortMarks(String letter) {
    final marks = letter.substring(1).codeUnits.toList()..sort();
    return letter[0] + String.fromCharCodes(marks);
  }
}

enum WordRecallPhase { read, delay, recall, review }

final class WordRecallRun implements RoundRun {
  WordRecallRun(this.deck);

  static const scoreVersion = 1;
  static const hideAction = '!';
  static const beginAction = '?';
  static const finishAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final WordRecallDeck deck;
  final _words = <String>[];
  var _round = 0;
  var _hits = 0;
  var _phase = WordRecallPhase.read;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.rounds.length;
  @override
  bool get reviewing => phase == WordRecallPhase.review;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && recalled.length == words.length;
  @override
  int get points => (100 * hits / opportunities).round();

  WordRecallPhase get phase => _phase;
  WordLanguage get language => deck.language;
  List<String> get words => deck.rounds[round];
  List<String> get entered => List.unmodifiable(_words);
  int get hits => _hits;
  int get opportunities =>
      deck.rounds.fold(0, (sum, round) => sum + round.length);

  Set<String> get recalled {
    final keys = _words
        .map((word) => RecallSpelling.key(word, language))
        .toSet();
    return {
      for (final word in words)
        if (keys.contains(RecallSpelling.key(word, language))) word,
    };
  }

  @override
  bool canApply(String action) => switch (phase) {
    WordRecallPhase.read => action == hideAction,
    WordRecallPhase.delay => action == beginAction,
    WordRecallPhase.review => action == advanceAction && !complete,
    WordRecallPhase.recall when action == finishAction => true,
    WordRecallPhase.recall => _canEnter(action),
  };

  bool _canEnter(String action) {
    if (_words.length >= words.length ||
        RecallSpelling.clean(action, language) != action) {
      return false;
    }
    final key = RecallSpelling.key(action, language);
    return !_words.any((word) => RecallSpelling.key(word, language) == key);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case hideAction:
        _phase = WordRecallPhase.delay;
      case beginAction:
        _phase = WordRecallPhase.recall;
      case finishAction:
        _hits += recalled.length;
        _phase = WordRecallPhase.review;
      case advanceAction:
        _round++;
        _words.clear();
        _phase = WordRecallPhase.read;
      default:
        _words.add(action);
    }
    return true;
  }
}
