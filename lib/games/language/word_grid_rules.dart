import 'package:characters/characters.dart';

import '../framework/choice_run.dart';
import '../framework/deck_cache.dart';
import '../framework/seeded_random.dart';
import 'word_builder_rules.dart';

/// Word Grid: trace words through touching letters on a small grid.
enum WordGridTier {
  starter(4, 3, 2, 4, 2),
  standard(4, 3, 2, 6, 3),
  advanced(5, 4, 3, 8, 3);

  const WordGridTier(
    this.side,
    this._englishMinimum,
    this._vietnameseMinimum,
    this.goal,
    this.rounds,
  );

  /// Grid side length.
  final int side;
  final int _englishMinimum;
  final int _vietnameseMinimum;

  /// Shortest accepted word, in letters (Vietnamese words are shorter).
  int minimum(WordLanguage language) =>
      language.compact ? _vietnameseMinimum : _englishMinimum;

  /// Words needed per board for full marks on that board.
  final int goal;
  final int rounds;
}

final class WordGridBoard {
  WordGridBoard._(this.side, List<String> letters, Set<String> words)
    : letters = List.unmodifiable(letters),
      words = Set.unmodifiable(words);

  final int side;
  final List<String> letters;

  /// Every lexicon word that can be traced on this board.
  final Set<String> words;

  bool adjacent(int a, int b) {
    final dr = (a ~/ side - b ~/ side).abs();
    final dc = (a % side - b % side).abs();
    return a != b && dr <= 1 && dc <= 1;
  }

  /// The word a path spells, or null if the path is not a valid trace.
  String? spell(List<int> path) {
    if (path.isEmpty || path.toSet().length != path.length) return null;
    for (var i = 0; i < path.length; i++) {
      if (path[i] < 0 || path[i] >= letters.length) return null;
      if (i > 0 && !adjacent(path[i - 1], path[i])) return null;
    }
    return path.map((i) => letters[i]).join();
  }
}

final class WordGridDeck {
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
      for (final tier in WordGridTier.values) {
        _generate(1, tier, language);
      }
      return true;
    } on StateError {
      return false;
    }
  }

  WordGridDeck({
    required int seed,
    required WordGridTier tier,
    required this.language,
  }) : boards = _cache.get((
         seed,
         tier,
         language,
       ), () => _generate(seed, tier, language));

  static final _cache =
      DeckCache<(int, WordGridTier, WordLanguage), List<WordGridBoard>>();

  /// A fixed 3 x 3 board for the guided practice round.
  WordGridDeck.practice(this.language)
    : boards = List.unmodifiable([
        switch (language) {
          WordLanguage.english => _fixed('catorsden', language),
          WordLanguage.vietnamese => _fixed('nhàcomáyt', language),
          _ => _generate(1, WordGridTier.values.first, language).first,
        },
      ]);

  static WordGridBoard _fixed(String letters, WordLanguage language) {
    final cells = letters.characters.toList();
    final probe = WordGridBoard._(3, cells, const {});
    return WordGridBoard._(3, cells, {
      for (final w in WordBoard.lexicon(language))
        if (w.characters.length >= 3 && _traceable(probe, w)) w,
    });
  }

  static const gameId = 'LAN16';
  static const generatorVersion = 2;
  static const maxSeed = SeededRandom.maxSeed;

  final WordLanguage language;
  final List<WordGridBoard> boards;

  static List<WordGridBoard> _generate(
    int seed,
    WordGridTier tier,
    WordLanguage language,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final lexicon = WordBoard.lexicon(language).toList()..sort();
    final candidates = [
      for (final w in lexicon)
        if (w.characters.length >= tier.minimum(language) &&
            w.characters.length <= tier.side + 2)
          w,
    ];
    final alphabet = {for (final w in lexicon) ...w.characters}.toList()
      ..sort();
    final boards = <WordGridBoard>[];
    var attempts = 0;
    while (boards.length < tier.rounds) {
      if (++attempts > 400) {
        throw StateError('No Word Grid board for $language $tier.');
      }
      final board = _try(random, tier, candidates, alphabet, lexicon, language);
      if (board != null && board.words.length >= tier.goal * 2) {
        boards.add(board);
      }
    }
    return List.unmodifiable(boards);
  }

  static WordGridBoard? _try(
    SeededRandom random,
    WordGridTier tier,
    List<String> candidates,
    List<String> alphabet,
    List<String> lexicon,
    WordLanguage language,
  ) {
    final side = tier.side;
    final cells = List<String?>.filled(side * side, null);
    // Place a few real words along random walks, then fill the rest.
    for (var placed = 0, tries = 0; placed < 4 && tries < 60; tries++) {
      final word = candidates[random.next(candidates.length)].characters
          .toList();
      final path = _walk(random, side, word, cells);
      if (path == null) continue;
      for (var i = 0; i < path.length; i++) {
        cells[path[i]] = word[i];
      }
      placed++;
    }
    final letters = [
      for (final c in cells) c ?? alphabet[random.next(alphabet.length)],
    ];
    final probe = WordGridBoard._(side, letters, const {});
    final found = <String>{
      for (final w in lexicon)
        if (w.characters.length >= tier.minimum(language) &&
            _traceable(probe, w))
          w,
    };
    return WordGridBoard._(side, letters, found);
  }

  static List<int>? _walk(
    SeededRandom random,
    int side,
    List<String> word,
    List<String?> cells,
  ) {
    for (var start = 0; start < 12; start++) {
      final path = <int>[];
      var at = random.next(side * side);
      var ok = true;
      for (var i = 0; i < word.length; i++) {
        if (i > 0) {
          final options =
              [
                    for (var dr = -1; dr <= 1; dr++)
                      for (var dc = -1; dc <= 1; dc++)
                        if (dr != 0 || dc != 0)
                          (at ~/ side + dr, at % side + dc),
                  ]
                  .where(
                    (p) => p.$1 >= 0 && p.$1 < side && p.$2 >= 0 && p.$2 < side,
                  )
                  .map((p) => p.$1 * side + p.$2)
                  .where((c) => !path.contains(c))
                  .toList();
          if (options.isEmpty) {
            ok = false;
            break;
          }
          at = options[random.next(options.length)];
        }
        if (cells[at] != null && cells[at] != word[i]) {
          ok = false;
          break;
        }
        path.add(at);
      }
      if (ok) return path;
    }
    return null;
  }

  /// Depth-first search for [word] through touching, unused cells.
  static bool _traceable(WordGridBoard board, String word) {
    final letters = word.characters.toList();
    bool from(int cell, int index, Set<int> used) {
      if (board.letters[cell] != letters[index]) return false;
      if (index == letters.length - 1) return true;
      used.add(cell);
      for (var next = 0; next < board.letters.length; next++) {
        if (!used.contains(next) &&
            board.adjacent(cell, next) &&
            from(next, index + 1, used)) {
          used.remove(cell);
          return true;
        }
      }
      used.remove(cell);
      return false;
    }

    for (var cell = 0; cell < board.letters.length; cell++) {
      if (from(cell, 0, {})) return true;
    }
    return false;
  }
}

enum WordGridTrace { accepted, tooShort, repeated, unknown, invalid }

/// Single-character actions, so a session stores them as one string: a cell
/// letter ('A' is cell 0) extends the pending trace, [submitAction] checks
/// it, [finishAction] ends the board and [advanceAction] moves on.
final class WordGridRun implements RoundRun {
  WordGridRun(this.deck, this.tier);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const submitAction = '.';
  static const finishAction = '!';
  static const clearAction = '~';
  static String cellAction(int cell) => String.fromCharCode(65 + cell);

  /// Bounds the replayable history per board.
  static const maxTracesPerBoard = 30;

  final WordGridDeck deck;
  final WordGridTier tier;
  final _found = <Set<String>>[];
  final _pending = <int>[];
  var _round = 0;
  var _traces = 0;
  var _reviewing = false;
  WordGridTrace? lastTrace;

  WordGridBoard get board => deck.boards[_round];
  List<int> get pending => List.unmodifiable(_pending);
  Set<String> get found =>
      Set.unmodifiable(_round < _found.length ? _found[_round] : const {});
  int get foundTotal => _found.fold(0, (sum, words) => sum + words.length);

  @override
  int get round => _round;
  @override
  int get roundCount => deck.boards.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && found.length >= tier.goal;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points {
    var sum = 0.0;
    for (final words in _found) {
      sum += (words.length / tier.goal).clamp(0, 1);
    }
    return (100 * sum / roundCount).round();
  }

  @override
  bool canApply(String action) {
    if (action.length != 1) return false;
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing) return false;
    if (action == finishAction) return true;
    if (action == clearAction) return _pending.isNotEmpty;
    if (action == submitAction) {
      return _pending.isNotEmpty && _traces < maxTracesPerBoard;
    }
    final cell = action.codeUnitAt(0) - 65;
    if (cell < 0 || cell >= board.letters.length) return false;
    // The pending trace must stay a valid path of touching, unused cells.
    return !_pending.contains(cell) &&
        (_pending.isEmpty || board.adjacent(_pending.last, cell)) &&
        _pending.length < board.letters.length;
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
        _traces = 0;
        _pending.clear();
        _reviewing = false;
        lastTrace = null;
      case finishAction:
        _pending.clear();
        _reviewing = true;
      case clearAction:
        _pending.clear();
      case submitAction:
        _traces++;
        final word = board.spell(_pending);
        _pending.clear();
        lastTrace = word == null
            ? WordGridTrace.invalid
            : word.characters.length < tier.minimum(deck.language)
            ? WordGridTrace.tooShort
            : _found[_round].contains(word)
            ? WordGridTrace.repeated
            : board.words.contains(word)
            ? WordGridTrace.accepted
            : WordGridTrace.unknown;
        if (lastTrace == WordGridTrace.accepted) _found[_round].add(word!);
        if (_traces >= maxTracesPerBoard) _reviewing = true;
      default:
        _pending.add(action.codeUnitAt(0) - 65);
    }
    return true;
  }
}
