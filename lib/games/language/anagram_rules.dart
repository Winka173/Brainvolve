import 'package:characters/characters.dart';

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'word_builder_rules.dart';

enum AnagramTier {
  starter(5, 3, 3, 2, 2),
  standard(7, 4, 5, 3, 3),
  advanced(9, 6, 7, 4, 5);

  const AnagramTier(
    this.rounds,
    this._englishMinimum,
    this._englishMaximum,
    this._vietnameseMinimum,
    this._vietnameseMaximum,
  );

  final int rounds;
  final int _englishMinimum;
  final int _englishMaximum;
  final int _vietnameseMinimum;
  final int _vietnameseMaximum;

  int minimum(WordLanguage language) =>
      language.compact ? _vietnameseMinimum : _englishMinimum;
  int maximum(WordLanguage language) =>
      language.compact ? _vietnameseMaximum : _englishMaximum;
}

final class AnagramPuzzle {
  AnagramPuzzle._(List<String> tiles, Set<String> answers)
    : tiles = List.unmodifiable(tiles),
      answers = Set.unmodifiable(answers);

  final List<String> tiles;
  final Set<String> answers;
}

final class AnagramDeck {
  AnagramDeck({
    required int seed,
    required AnagramTier tier,
    required this.language,
  }) : puzzles = _generate(seed, tier, language);

  AnagramDeck.practice(this.language)
    : puzzles = List.unmodifiable([
        switch (language) {
          WordLanguage.english => AnagramPuzzle._(
            const ['t', 'c', 'a'],
            const {'act', 'cat'},
          ),
          WordLanguage.vietnamese => AnagramPuzzle._(
            const ['à', 'h', 'n'],
            const {'hàn', 'nhà'},
          ),
          _ => _generate(1, AnagramTier.values.first, language).first,
        },
      ]);

  static const gameId = 'LAN02';
  static const generatorVersion = 2;
  static const maxSeed = SeededRandom.maxSeed;

  final WordLanguage language;
  final List<AnagramPuzzle> puzzles;

  /// Grouped per language on first use: all of them together hold the screen
  /// for seconds, in the game and when a backup with a session is restored.
  static final _pools = <WordLanguage, Map<AnagramTier, List<Set<String>>>>{};

  static Map<AnagramTier, List<Set<String>>> _groupWords(
    WordLanguage language,
  ) {
    final groups = <String, Set<String>>{};
    for (final word in WordBoard.lexicon(language)) {
      final signature = (word.characters.toList()..sort()).join();
      (groups[signature] ??= {}).add(word);
    }
    return {
      for (final tier in AnagramTier.values)
        tier: [
          for (final MapEntry(key: signature, value: words) in groups.entries)
            if (signature.characters.length >= tier.minimum(language) &&
                signature.characters.length <= tier.maximum(language) &&
                _permutations(signature.characters) > words.length)
              words,
        ],
    };
  }

  static int _permutations(Characters letters) {
    final counts = <String, int>{};
    for (final letter in letters) {
      counts.update(letter, (count) => count + 1, ifAbsent: () => 1);
    }
    int factorial(int count) {
      var result = 1;
      for (var factor = 2; factor <= count; factor++) {
        result *= factor;
      }
      return result;
    }

    final divisor = counts.values.map(factorial).fold(1, (a, b) => a * b);
    return factorial(letters.length) ~/ divisor;
  }

  static List<AnagramPuzzle> _generate(
    int seed,
    AnagramTier tier,
    WordLanguage language,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final eligible = [...(_pools[language] ??= _groupWords(language))[tier]!];
    random.shuffle(eligible);
    if (tier == AnagramTier.standard) {
      final multiple = eligible.indexWhere((words) => words.length > 1);
      final words = eligible.removeAt(multiple);
      eligible.insert(random.next(tier.rounds), words);
    }
    return List.unmodifiable([
      for (final answers in eligible.take(tier.rounds))
        AnagramPuzzle._(_scramble(answers, random), answers),
    ]);
  }

  static List<String> _scramble(Set<String> answers, SeededRandom random) {
    final start = answers.first.characters.toList();
    random.shuffle(start);
    if (!answers.contains(start.join())) return start;

    // Visit valid words only. Since transpositions connect all permutations,
    // one of their neighbors must be a non-word for every eligible rack.
    final visited = {start.join()};
    final queue = [start];
    for (var index = 0; index < queue.length; index++) {
      final current = queue[index];
      for (var left = 0; left < current.length - 1; left++) {
        for (var right = left + 1; right < current.length; right++) {
          if (current[left] == current[right]) continue;
          final next = [...current];
          next[left] = current[right];
          next[right] = current[left];
          final word = next.join();
          if (!answers.contains(word)) return next;
          if (visited.add(word)) queue.add(next);
        }
      }
    }
    throw StateError('The rack has no scrambled arrangement.');
  }
}

final class AnagramRun implements RoundRun {
  AnagramRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const submitAction = 's';
  static const clearAction = 'c';

  final AnagramDeck deck;
  final _selected = <int>[];
  int _round = 0;
  int _correct = 0;
  bool _reviewing = false;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && puzzle.answers.contains(word);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  AnagramPuzzle get puzzle => deck.puzzles[round];
  List<int> get selected => List.unmodifiable(_selected);
  String get word => _selected.map((index) => puzzle.tiles[index]).join();
  int get totalCorrect => _correct;

  @override
  bool canApply(String action) {
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing) return false;
    if (action == submitAction) return _selected.length == puzzle.tiles.length;
    if (action == clearAction) return _selected.isNotEmpty;
    if (action.length != 1) return false;
    final slot = action.codeUnitAt(0) - 48;
    return slot >= 0 && slot < puzzle.tiles.length;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _selected.clear();
        _round++;
        _reviewing = false;
      case submitAction:
        _reviewing = true;
        if (correct) _correct++;
      case clearAction:
        _selected.clear();
      default:
        final slot = int.parse(action);
        if (!_selected.remove(slot)) _selected.add(slot);
    }
    return true;
  }
}
