import 'package:characters/characters.dart';

import '../framework/seeded_random.dart';
import 'word_builder_content.dart';
import 'lexicon_en.dart';
import 'lexicon_vi.dart';

enum WordLanguage { english, vietnamese }

enum WordTier {
  starter(tiles: 5, goal: 3, rounds: 4, minRack: 4),
  standard(tiles: 7, goal: 4, rounds: 5, minRack: 5),
  advanced(tiles: 8, goal: 5, rounds: 6, minRack: 6);

  const WordTier({
    required this.tiles,
    required this.goal,
    required this.rounds,
    required this.minRack,
  });

  final int tiles;
  final int goal;
  final int rounds;
  final int minRack;

  int minimum(WordLanguage language) => language == WordLanguage.english
      ? (this == WordTier.advanced ? 4 : 3)
      : (this == WordTier.advanced ? 3 : 2);
}

final class WordBoard {
  WordBoard._(
    this.seed,
    this.tier,
    this.language,
    List<String> tiles,
    Set<String> solutions,
  ) : tiles = List.unmodifiable(tiles),
      solutions = Set.unmodifiable(solutions);

  static const gameId = 'LAN01';
  static const generatorVersion = 1;
  static const lexiconVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  static WordBoard practice(WordLanguage language) => WordBoard.generate(
    seed: language == WordLanguage.english ? 19 : 7,
    tier: WordTier.starter,
    language: language,
  );

  factory WordBoard.generate({
    required int seed,
    required WordTier tier,
    required WordLanguage language,
  }) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final catalogue = _catalogues[language]!;
    final tiles = _tiles(seed, tier, catalogue);
    return WordBoard._(
      seed,
      tier,
      language,
      tiles,
      catalogue.matching(tiles, tier.minimum(language)),
    );
  }

  static int roundSeed(int seed, int index) =>
      (seed - 1 + index * 104729) % maxSeed + 1;

  static bool acceptsAll({
    required int seed,
    required WordTier tier,
    required WordLanguage language,
    required List<String> words,
  }) {
    if (words.length > tier.goal || words.toSet().length != words.length) {
      return false;
    }
    if (words.isEmpty) return true;
    final catalogue = _catalogues[language]!;
    final available = _Catalogue._frequencies(_tiles(seed, tier, catalogue));
    return words.every(
      (word) => catalogue.accepts(word, tier.minimum(language), available),
    );
  }

  static List<String> _tiles(int seed, WordTier tier, _Catalogue catalogue) {
    final random = SeededRandom(seed);
    final choices = catalogue.racksByTier[tier]!;
    final tiles = choices[random.next(choices.length)].toList();
    while (tiles.length < tier.tiles) {
      tiles.add(catalogue.alphabet[random.next(catalogue.alphabet.length)]);
    }
    random.shuffle(tiles);
    return tiles;
  }

  final int seed;
  final WordTier tier;
  final WordLanguage language;
  final List<String> tiles;
  final Set<String> solutions;
  int get minimum => tier.minimum(language);

  /// Every accepted word for the word games: the Word Builder catalogue plus
  /// the larger authored everyday list. Word Builder itself keeps its own
  /// catalogue, so its decks do not change.
  static Set<String> lexicon(WordLanguage language) =>
      _lexicons[language] ??= Set.unmodifiable({
        ..._catalogues[language]!.words,
        ...switch (language) {
          WordLanguage.english => englishLexicon,
          WordLanguage.vietnamese => vietnameseLexicon,
        }.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty),
      });

  static final _lexicons = <WordLanguage, Set<String>>{};

  /// Word Builder's own accepted words (its boards score only these).
  static Set<String> catalogue(WordLanguage language) =>
      _catalogues[language]!.words;

  /// Only the authored everyday words: answers players should know.
  static Set<String> commonWords(WordLanguage language) =>
      _common[language] ??= Set.unmodifiable(
        switch (language) {
          WordLanguage.english => englishLexicon,
          WordLanguage.vietnamese => vietnameseLexicon,
        }.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty),
      );

  static final _common = <WordLanguage, Set<String>>{};

  static final _catalogues = {
    WordLanguage.english: _Catalogue(
      WordLanguage.english,
      englishWords,
      englishRacks,
      'etaoinshrdlu',
    ),
    WordLanguage.vietnamese: _Catalogue(
      WordLanguage.vietnamese,
      vietnameseWords,
      vietnameseRacks,
      'aăâbchnmoteàáảạó',
    ),
  };
}

final class _Catalogue {
  _Catalogue(this.language, String content, List<String> racks, String letters)
    : words = Set.unmodifiable(content.trim().split(RegExp(r'\s+'))),
      alphabet = letters.characters.toList() {
    final candidates = racks.map((rack) => rack.characters.toList()).toList();
    for (final tier in WordTier.values) {
      final matchingRacks = candidates
          .where(
            (tiles) =>
                tiles.length >= tier.minRack &&
                tiles.length <= tier.tiles &&
                matching(tiles, tier.minimum(language)).length >= tier.goal,
          )
          .toList();
      if (matchingRacks.isEmpty) {
        throw StateError('No solvable Word Builder racks.');
      }
      racksByTier[tier] = matchingRacks;
    }
  }

  final WordLanguage language;
  final Set<String> words;
  final List<String> alphabet;
  late final _wordCounts = {
    for (final word in words)
      word: (
        size: word.characters.length,
        counts: _frequencies(word.characters),
      ),
  };
  final racksByTier = <WordTier, List<List<String>>>{};

  Set<String> matching(List<String> tiles, int minimum) {
    final available = _frequencies(tiles);
    return {
      for (final entry in _wordCounts.entries)
        if (entry.value.size >= minimum &&
            entry.value.size <= tiles.length &&
            entry.value.counts.entries.every(
              (letter) => (available[letter.key] ?? 0) >= letter.value,
            ))
          entry.key,
    };
  }

  bool accepts(String word, int minimum, Map<String, int> available) {
    final entry = _wordCounts[word];
    return entry != null &&
        entry.size >= minimum &&
        entry.counts.entries.every(
          (letter) => (available[letter.key] ?? 0) >= letter.value,
        );
  }

  static Map<String, int> _frequencies(Iterable<String> letters) {
    final counts = <String, int>{};
    for (final letter in letters) {
      counts.update(letter, (total) => total + 1, ifAbsent: () => 1);
    }
    return counts;
  }
}

enum WordGuess { accepted, tooShort, repeated, unknown }

final class WordRound {
  WordRound(this.board);

  final WordBoard board;
  final _words = <String>{};
  List<String> get words => List.unmodifiable(_words);
  bool get complete => _words.length == board.tier.goal;

  WordGuess submit(List<int> indices) {
    final (word, guess) = inspect(indices);
    if (guess == WordGuess.accepted) _words.add(word);
    return guess;
  }

  (String, WordGuess) inspect(List<int> indices) {
    final distinct = indices.toSet();
    if (distinct.length != indices.length) {
      throw ArgumentError('A tile can be used once per word.');
    }
    for (final index in distinct) {
      RangeError.checkValidIndex(index, board.tiles, 'index');
    }
    final word = indices.map((index) => board.tiles[index]).join();
    if (indices.length < board.minimum) return (word, WordGuess.tooShort);
    return (word, _grade(word));
  }

  WordGuess add(String word) {
    final guess = _grade(word);
    if (guess == WordGuess.accepted) _words.add(word);
    return guess;
  }

  WordGuess _grade(String word) {
    if (!board.solutions.contains(word)) return WordGuess.unknown;
    if (_words.contains(word)) return WordGuess.repeated;
    if (complete) throw StateError('This word round is complete.');
    return WordGuess.accepted;
  }
}

final class WordRun {
  WordRun({required this.seed, required this.tier, required this.language}) {
    RangeError.checkValueInInterval(seed, 1, WordBoard.maxSeed, 'seed');
  }

  static const scoreVersion = 1;

  final int seed;
  final WordTier tier;
  final WordLanguage language;
  final _rounds = <List<String>>[];
  WordRound? _active;

  int get answered => _rounds.length;
  int get found => _rounds.fold(0, (count, words) => count + words.length);
  bool get complete => answered == tier.rounds;
  int get points => (100 * found / (tier.rounds * tier.goal)).round();

  WordRound get round {
    if (complete) throw StateError('This word session is complete.');
    return _active ??= WordRound(
      WordBoard.generate(
        seed: WordBoard.roundSeed(seed, answered),
        tier: tier,
        language: language,
      ),
    );
  }

  void advance() {
    _rounds.add(round.words);
    _active = null;
  }
}
