import 'dart:typed_data';

import 'package:characters/characters.dart';

import '../../content/content_index.dart';
import '../framework/seeded_random.dart';
import 'lexicon_en.dart';
import 'lexicon_vi.dart';
import 'word_builder_content.dart';
import 'word_language.dart';

export 'word_language.dart';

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

  int minimum(WordLanguage language) => language.compact
      ? (this == WordTier.advanced ? 3 : 2)
      : (this == WordTier.advanced ? 4 : 3);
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
    seed: switch (language) {
      WordLanguage.english => 19,
      WordLanguage.vietnamese => 7,
      _ => 1,
    },
    tier: WordTier.starter,
    language: language,
  );

  factory WordBoard.generate({
    required int seed,
    required WordTier tier,
    required WordLanguage language,
  }) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final catalogue = _catalogue(language);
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
    final catalogue = _catalogue(language);
    return catalogue.accepts(
      words,
      _tiles(seed, tier, catalogue),
      tier.minimum(language),
    );
  }

  static List<String> _tiles(int seed, WordTier tier, _Catalogue catalogue) {
    final random = SeededRandom(seed);
    final choices = catalogue.racks(tier);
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
        if (supports(language)) ..._catalogue(language).words,
        ...commonWords(language),
      });

  /// Words accepted when a player types or guesses: [lexicon] plus the
  /// language's open-data list (never used to build puzzles).
  static Set<String> accepted(WordLanguage language) =>
      _accepted[language] ??= Set.unmodifiable({
        ...lexicon(language),
        ..._split(contentText(language, ContentKey.valid)),
      });

  static final _accepted = <WordLanguage, Set<String>>{};

  /// Languages with an everyday word list for the word games: the ones that
  /// [qualifies] holds for. Written down because working it out reads every
  /// language's words, which held the screen for many seconds when a game
  /// was opened; test/word_languages_test.dart checks the list.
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
    WordLanguage.bengali,
  ];

  /// Whether [language] has an everyday word list for the word games.
  static bool supports(WordLanguage language) => languages.contains(language);

  /// Whether the content of [language] is enough for every tier.
  static bool qualifies(WordLanguage language) {
    if (commonWords(language).length < 200) return false;
    final catalogue = _build(language);
    return WordTier.values.every((tier) => catalogue.racks(tier).isNotEmpty);
  }

  static Iterable<String> _split(String? text) =>
      (text ?? '').trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);

  static final _lexicons = <WordLanguage, Set<String>>{};

  /// Word Builder's own accepted words (its boards score only these).
  static Set<String> catalogue(WordLanguage language) =>
      _catalogue(language).words;

  /// Only the authored everyday words: answers players should know.
  static Set<String> commonWords(WordLanguage language) =>
      _common[language] ??= Set.unmodifiable([
        ..._split(switch (language) {
          WordLanguage.english => englishLexicon,
          WordLanguage.vietnamese => vietnameseLexicon,
          _ => null,
        }),
        ..._split(addedText(language, ContentKey.words)),
      ]);

  static final _common = <WordLanguage, Set<String>>{};

  static final _catalogues = <WordLanguage, _Catalogue>{};

  /// English and Vietnamese keep their authored catalogues. Other languages
  /// use their everyday words: racks are words that fit a tier, and filler
  /// tiles are the twelve most frequent letters.
  static _Catalogue _catalogue(WordLanguage language) =>
      _catalogues[language] ??= supports(language)
      ? _build(language)
      : throw StateError('No solvable Word Builder racks.');

  static _Catalogue _build(WordLanguage language) => switch (language) {
    WordLanguage.english => _Catalogue(
      language,
      englishWords,
      englishRacks,
      'etaoinshrdlu',
    ),
    WordLanguage.vietnamese => _Catalogue(
      language,
      vietnameseWords,
      vietnameseRacks,
      'aăâbchnmoteàáảạó',
    ),
    _ => _derived(language),
  };

  static _Catalogue _derived(WordLanguage language) {
    final words = commonWords(language).toList()..sort();
    final counts = <String, int>{};
    for (final word in words) {
      for (final letter in word.characters) {
        counts.update(letter, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final letters = counts.keys.toList()
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
    final racks = [
      for (final word in words)
        if (word.characters.length >= WordTier.starter.minRack &&
            word.characters.length <= WordTier.advanced.tiles)
          word,
    ];
    return _Catalogue(
      language,
      words.join(' '),
      racks,
      letters.take(12).join(),
    );
  }
}

final class _Catalogue {
  _Catalogue(this.language, String content, List<String> racks, String letters)
    : words = Set.unmodifiable(content.trim().split(RegExp(r'\s+'))),
      alphabet = letters.characters.toList(),
      _candidates = [for (final rack in racks) rack.characters.toList()] {
    for (final word in words) {
      final spelled = Uint16List.fromList([
        for (final letter in word.characters)
          _ids.putIfAbsent(letter, () => _ids.length),
      ]);
      _places[word] = _spelled.length;
      _spelled.add(spelled);
      _masks.add(_maskOf(spelled));
    }
    _free = Uint8List(_ids.length);
  }

  final WordLanguage language;
  final Set<String> words;
  final List<String> alphabet;
  final List<List<String>> _candidates;

  /// Every word as letter numbers, in the order of [words], with a bit set of
  /// its letters that turns most words away before they are counted.
  final _ids = <String, int>{};
  final _places = <String, int>{};
  final _spelled = <Uint16List>[];
  final _masks = <int>[];

  /// How many tiles of each letter are free; all zero between searches.
  late final Uint8List _free;

  final _racks = <WordTier, List<List<String>>>{};

  /// Racks that hold enough words for [tier], found on first use.
  List<List<String>> racks(WordTier tier) => _racks[tier] ??= [
    for (final tiles in _candidates)
      if (tiles.length >= tier.minRack &&
          tiles.length <= tier.tiles &&
          _search(tiles, tier.minimum(language), limit: tier.goal).length >=
              tier.goal)
        tiles,
  ];

  Set<String> matching(List<String> tiles, int minimum) {
    final found = _search(tiles, minimum).toSet();
    var place = 0;
    return {
      for (final word in words)
        if (found.contains(place++)) word,
    };
  }

  /// Whether every one of [chosen] is a word these tiles can spell.
  bool accepts(List<String> chosen, List<String> tiles, int minimum) {
    final found = _search(tiles, minimum).toSet();
    return chosen.every((word) => found.contains(_places[word]));
  }

  static int _maskOf(Iterable<int> letters) =>
      letters.fold(0, (mask, letter) => mask | 1 << letter % 31);

  /// The places of the words that [tiles] can spell, at most [limit].
  List<int> _search(List<String> tiles, int minimum, {int? limit}) {
    final rack = [for (final tile in tiles) ?_ids[tile]];
    final absent = ~_maskOf(rack);
    for (final letter in rack) {
      _free[letter]++;
    }
    final found = <int>[];
    for (var place = 0; place < _spelled.length; place++) {
      if (_masks[place] & absent != 0) continue;
      final word = _spelled[place];
      if (word.length < minimum || word.length > tiles.length) continue;
      var used = 0;
      var fits = true;
      while (fits && used < word.length) {
        final letter = word[used];
        if (_free[letter] == 0) {
          fits = false;
        } else {
          _free[letter]--;
          used++;
        }
      }
      while (used > 0) {
        _free[word[--used]]++;
      }
      if (fits) {
        found.add(place);
        if (found.length == limit) break;
      }
    }
    for (final letter in rack) {
      _free[letter] = 0;
    }
    return found;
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

  /// Whether each finished tray reached its goal, oldest first.
  List<bool> get fullRounds => [
    for (final words in _rounds) words.length >= tier.goal,
  ];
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
