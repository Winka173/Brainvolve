import 'package:characters/characters.dart';

import '../framework/choice_run.dart';
import '../framework/deck_cache.dart';
import '../framework/seeded_random.dart';
import 'word_builder_rules.dart';

/// Letter Hive: make words from seven letters; every word must use the
/// centre letter, and letters may repeat.
enum LetterHiveTier {
  starter(3, 2, 4, 2),
  standard(3, 2, 6, 2),
  advanced(4, 2, 7, 3);

  const LetterHiveTier(
    this._englishMinimum,
    this._vietnameseMinimum,
    this.goal,
    this.rounds,
  );

  final int _englishMinimum;
  final int _vietnameseMinimum;

  /// Words needed per hive for full marks on it.
  final int goal;
  final int rounds;

  int minimum(WordLanguage language) =>
      language.compact ? _vietnameseMinimum : _englishMinimum;
}

final class LetterHive {
  LetterHive._(this.centre, List<String> outer, Set<String> words)
    : outer = List.unmodifiable(outer),
      words = Set.unmodifiable(words);

  final String centre;

  /// The six other letters, in display order.
  final List<String> outer;

  /// Every accepted word in this hive.
  final Set<String> words;

  List<String> get letters => [centre, ...outer];
}

final class LetterHiveDeck {
  /// Languages whose word list builds a deck at every tier: the ones that
  /// [qualifies] holds for. Written down because working it out builds decks
  /// in every language; test/word_languages_test.dart checks the list.
  static const languages = [
    WordLanguage.english,
    WordLanguage.vietnamese,
    WordLanguage.spanish,
    WordLanguage.portuguese,
    WordLanguage.french,
    WordLanguage.german,
    WordLanguage.italian,
    WordLanguage.dutch,
    WordLanguage.russian,
    WordLanguage.ukrainian,
    WordLanguage.polish,
    WordLanguage.turkish,
    WordLanguage.indonesian,
    WordLanguage.malay,
    WordLanguage.filipino,
    WordLanguage.thai,
    WordLanguage.arabic,
    WordLanguage.urdu,
  ];

  /// Whether the words of [language] build a deck at every tier.
  static bool qualifies(WordLanguage language) {
    try {
      for (final tier in LetterHiveTier.values) {
        _generate(1, tier, language);
      }
      return true;
    } on StateError {
      return false;
    }
  }

  LetterHiveDeck({
    required int seed,
    required LetterHiveTier tier,
    required this.language,
  }) : hives = _cache.get((
         seed,
         tier,
         language,
       ), () => _generate(seed, tier, language));

  static final _cache =
      DeckCache<(int, LetterHiveTier, WordLanguage), List<LetterHive>>();

  LetterHiveDeck.practice(this.language)
    : hives = List.unmodifiable([
        switch (language) {
          WordLanguage.english => _make(
            'a',
            ['t', 'c', 'r', 'e', 's', 'p'],
            language,
            3,
          ),
          WordLanguage.vietnamese => _make(
            'a',
            ['n', 'h', 'c', 'm', 't', 'b'],
            language,
            3,
          ),
          _ => _generate(1, LetterHiveTier.values.first, language).first,
        },
      ]);

  static const gameId = 'LAN21';
  static const generatorVersion = 2;
  static const maxSeed = SeededRandom.maxSeed;

  final WordLanguage language;
  final List<LetterHive> hives;

  static LetterHive _make(
    String centre,
    List<String> outer,
    WordLanguage language,
    int minimum,
  ) {
    final allowed = {centre, ...outer};
    return LetterHive._(centre, outer, {
      for (final w in WordBoard.lexicon(language))
        if (w.characters.length >= minimum &&
            w.characters.contains(centre) &&
            w.characters.every(allowed.contains))
          w,
    });
  }

  static List<LetterHive> _generate(
    int seed,
    LetterHiveTier tier,
    WordLanguage language,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final lexicon = WordBoard.lexicon(language).toList()..sort();
    final alphabet = {for (final w in lexicon) ...w.characters}.toList()
      ..sort();
    final minimum = tier.minimum(language);
    final hives = <LetterHive>[];
    final centres = <String>{};
    for (var attempt = 0; hives.length < tier.rounds; attempt++) {
      if (attempt > 2000) throw StateError('No hive for $language $tier.');
      // Start from the letters of one or two words, then fill to seven.
      final letters = <String>{};
      while (letters.length < 7) {
        final w = lexicon[random.next(lexicon.length)].characters;
        if (letters.length + w.toSet().length <= 7) {
          letters.addAll(w);
        } else if (letters.length >= 4) {
          letters.add(alphabet[random.next(alphabet.length)]);
        }
      }
      final list = letters.toList()..sort();
      random.shuffle(list);
      final centre = list.first;
      if (centres.contains(centre)) continue;
      final hive = _make(centre, list.sublist(1), language, minimum);
      if (hive.words.length >= tier.goal + 2) {
        hives.add(hive);
        centres.add(centre);
      }
    }
    return List.unmodifiable(hives);
  }
}

enum HiveWord { accepted, tooShort, noCentre, repeated, unknown }

/// Single-character actions: a hive letter types it, [deleteAction] removes
/// the last letter, [submitAction] checks the word, [finishAction] ends the
/// hive and [advanceAction] moves on.
final class LetterHiveRun implements RoundRun {
  LetterHiveRun(this.deck, this.tier);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const deleteAction = '<';
  static const submitAction = '.';
  static const finishAction = '!';
  static const maxLetters = 12;
  static const maxTriesPerHive = 40;

  final LetterHiveDeck deck;
  final LetterHiveTier tier;
  final _found = <Set<String>>[];
  final _typing = <String>[];
  var _round = 0;
  var _tries = 0;
  var _reviewing = false;
  HiveWord? lastWord;

  LetterHive get hive => deck.hives[_round];
  List<String> get typing => List.unmodifiable(_typing);
  Set<String> get found =>
      Set.unmodifiable(_round < _found.length ? _found[_round] : const {});
  int get foundTotal => _found.fold(0, (n, f) => n + f.length);

  @override
  int get round => _round;
  @override
  int get roundCount => deck.hives.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && found.length >= tier.goal;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points {
    var sum = 0.0;
    for (final f in _found) {
      sum += (f.length / tier.goal).clamp(0, 1);
    }
    return (100 * sum / roundCount).round();
  }

  @override
  bool canApply(String action) {
    if (action.characters.length != 1) return false;
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing) return false;
    if (action == finishAction) return true;
    if (action == deleteAction) return _typing.isNotEmpty;
    if (action == submitAction) {
      return _typing.isNotEmpty && _tries < maxTriesPerHive;
    }
    return _typing.length < maxLetters && hive.letters.contains(action);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    while (_found.length <= _round) {
      _found.add({});
    }
    switch (action) {
      case advanceAction:
        _round++;
        _tries = 0;
        _typing.clear();
        _reviewing = false;
        lastWord = null;
      case finishAction:
        _typing.clear();
        _reviewing = true;
      case deleteAction:
        _typing.removeLast();
      case submitAction:
        _tries++;
        final word = _typing.join();
        _typing.clear();
        lastWord = word.characters.length < tier.minimum(deck.language)
            ? HiveWord.tooShort
            : !word.characters.contains(hive.centre)
            ? HiveWord.noCentre
            : _found[_round].contains(word)
            ? HiveWord.repeated
            : hive.words.contains(word)
            ? HiveWord.accepted
            : HiveWord.unknown;
        if (lastWord == HiveWord.accepted) _found[_round].add(word);
        if (_tries >= maxTriesPerHive) _reviewing = true;
      default:
        _typing.add(action);
    }
    return true;
  }
}
