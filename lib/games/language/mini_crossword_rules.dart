import 'package:characters/characters.dart';

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../../content/content_index.dart';
import 'word_builder_rules.dart';

/// Mini Crossword: small crosswords whose clues come from the authored
/// synonym and antonym lists ("means the same as …", "opposite of …").
enum MiniCrosswordTier {
  starter(3, 1),
  standard(4, 2),
  advanced(5, 2);

  const MiniCrosswordTier(this.words, this.rounds);

  final int words;
  final int rounds;
}

enum ClueKind { same, opposite }

final class CrosswordClue {
  const CrosswordClue(this.answer, this.kind, this.hint);

  final String answer;
  final ClueKind kind;

  /// The word the clue refers to.
  final String hint;
}

final class CrosswordEntry {
  CrosswordEntry._(this.clue, this.row, this.col, this.across);

  final CrosswordClue clue;
  final int row;
  final int col;
  final bool across;

  List<String> get letters => clue.answer.characters.toList();
  List<(int, int)> get cells => [
    for (var i = 0; i < letters.length; i++)
      across ? (row, col + i) : (row + i, col),
  ];
}

final class CrosswordPuzzle {
  CrosswordPuzzle._(List<CrosswordEntry> entries, this.rows, this.cols)
    : entries = List.unmodifiable(entries);

  final List<CrosswordEntry> entries;
  final int rows;
  final int cols;

  /// The solution letter in each used cell.
  late final Map<(int, int), String> solution = {
    for (final e in entries)
      for (final (i, cell) in e.cells.indexed) cell: e.letters[i],
  };
}

/// Clues whose answers are single words without spaces.
List<CrosswordClue> crosswordClues(WordLanguage language) {
  final synonyms = contentText(language, ContentKey.synonyms) ?? '';
  final antonyms = contentText(language, ContentKey.antonyms) ?? '';
  List<List<String>> lines(String text) => [
    for (final line in text.trim().split('\n'))
      [for (final w in line.split(',')) w.trim()],
  ];
  bool usable(String w) =>
      !w.contains(' ') && w.characters.length >= 3 && w.characters.length <= 7;
  final clues = <CrosswordClue>[];
  for (final group in lines(synonyms)) {
    for (final answer in group.where(usable)) {
      final hint = group.firstWhere((w) => w != answer);
      clues.add(CrosswordClue(answer, ClueKind.same, hint));
    }
  }
  for (final pair in lines(antonyms)) {
    if (pair.length != 2) continue;
    for (final (i, answer) in pair.indexed) {
      if (usable(answer)) {
        clues.add(CrosswordClue(answer, ClueKind.opposite, pair[1 - i]));
      }
    }
  }
  final seen = <String>{};
  return [
    for (final c in clues)
      if (seen.add(c.answer)) c,
  ];
}

final class MiniCrosswordDeck {
  /// Languages with enough clue words to build crosswords.
  static List<WordLanguage> get languages => [
    for (final language in WordLanguage.values)
      if (crosswordClues(language).length >= 40) language,
  ];

  MiniCrosswordDeck({
    required int seed,
    required MiniCrosswordTier tier,
    required this.language,
  }) : puzzles = _generate(seed, tier, language);

  MiniCrosswordDeck.practice(this.language)
    : puzzles = List.unmodifiable([
        _build(crosswordClues(language), 2, SeededRandom(7))!,
      ]);

  static const gameId = 'LAN22';
  static const generatorVersion = 5;
  static const maxSeed = SeededRandom.maxSeed;
  static const maxSide = 9;

  final WordLanguage language;
  final List<CrosswordPuzzle> puzzles;

  static List<CrosswordPuzzle> _generate(
    int seed,
    MiniCrosswordTier tier,
    WordLanguage language,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final clues = crosswordClues(language);
    final puzzles = <CrosswordPuzzle>[];
    final used = <String>{};
    for (var attempt = 0; puzzles.length < tier.rounds; attempt++) {
      if (attempt > 500) throw StateError('No crossword for $language $tier.');
      final pool = [
        for (final c in clues)
          if (!used.contains(c.answer)) c,
      ];
      final puzzle = _build(pool, tier.words, random);
      if (puzzle == null) continue;
      puzzles.add(puzzle);
      used.addAll(puzzle.entries.map((e) => e.clue.answer));
    }
    return List.unmodifiable(puzzles);
  }

  /// Greedy placement: each new word must cross a placed word on a shared
  /// letter, and words may only touch where they cross.
  static CrosswordPuzzle? _build(
    List<CrosswordClue> pool,
    int count,
    SeededRandom random,
  ) {
    final order = [...pool];
    random.shuffle(order);
    final grid = <(int, int), String>{};
    final entries = <CrosswordEntry>[];
    bool fits(CrosswordEntry e) {
      final letters = e.letters;
      var crosses = 0;
      final dr = e.across ? 0 : 1, dc = e.across ? 1 : 0;
      final before = (e.row - dr, e.col - dc);
      final after = (e.row + dr * letters.length, e.col + dc * letters.length);
      if (grid.containsKey(before) || grid.containsKey(after)) return false;
      for (final (i, cell) in e.cells.indexed) {
        final have = grid[cell];
        if (have != null) {
          if (have != letters[i]) return false;
          crosses++;
          continue;
        }
        // Side neighbours must be empty where the word does not cross.
        final side1 = (cell.$1 + dc, cell.$2 + dr);
        final side2 = (cell.$1 - dc, cell.$2 - dr);
        if (grid.containsKey(side1) || grid.containsKey(side2)) return false;
      }
      if (entries.isNotEmpty && crosses == 0) return false;
      // Words may only share cells with words running the other way.
      final mine = e.cells.toSet();
      for (final placed in entries) {
        if (placed.across == e.across && placed.cells.any(mine.contains)) {
          return false;
        }
      }
      if (crosses == letters.length) return false;
      final cells = {...grid.keys, ...e.cells};
      final rows = cells.map((c) => c.$1), cols = cells.map((c) => c.$2);
      return rows.reduce((a, b) => a > b ? a : b) -
                  rows.reduce((a, b) => a < b ? a : b) <
              maxSide &&
          cols.reduce((a, b) => a > b ? a : b) -
                  cols.reduce((a, b) => a < b ? a : b) <
              maxSide;
    }

    for (final clue in order) {
      if (entries.length == count) break;
      if (entries.any((e) => e.clue.answer == clue.answer)) continue;
      final letters = clue.answer.characters.toList();
      final options = <CrosswordEntry>[];
      if (entries.isEmpty) {
        options.add(CrosswordEntry._(clue, 0, 0, true));
      } else {
        for (final MapEntry(key: cell, value: letter) in grid.entries) {
          for (var i = 0; i < letters.length; i++) {
            if (letters[i] != letter) continue;
            for (final across in [true, false]) {
              options.add(
                CrosswordEntry._(
                  clue,
                  across ? cell.$1 : cell.$1 - i,
                  across ? cell.$2 - i : cell.$2,
                  across,
                ),
              );
            }
          }
        }
        options.sort(
          (a, b) => '${a.row},${a.col},${a.across}'.compareTo(
            '${b.row},${b.col},${b.across}',
          ),
        );
        random.shuffle(options);
      }
      for (final e in options) {
        if (fits(e)) {
          entries.add(e);
          for (final (i, cell) in e.cells.indexed) {
            grid[cell] = e.letters[i];
          }
          break;
        }
      }
    }
    if (entries.length < count) return null;
    final minRow = grid.keys.map((c) => c.$1).reduce((a, b) => a < b ? a : b);
    final minCol = grid.keys.map((c) => c.$2).reduce((a, b) => a < b ? a : b);
    final moved = [
      for (final e in entries)
        CrosswordEntry._(e.clue, e.row - minRow, e.col - minCol, e.across),
    ];
    final rows =
        grid.keys.map((c) => c.$1 - minRow).reduce((a, b) => a > b ? a : b) + 1;
    final cols =
        grid.keys.map((c) => c.$2 - minCol).reduce((a, b) => a > b ? a : b) + 1;
    return CrosswordPuzzle._(moved, rows, cols);
  }
}

/// Single-character actions: '0'..'9' selects a clue, a keyboard letter
/// fills the next empty cell of the selected word, [deleteAction] clears
/// the last filled cell of it, [checkAction] grades the puzzle and
/// [advanceAction] moves on.
final class MiniCrosswordRun implements RoundRun {
  MiniCrosswordRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const deleteAction = '<';
  static const checkAction = '.';

  final MiniCrosswordDeck deck;
  final _fills = <(int, int), String>{};
  final _right = <int>[];
  var _round = 0;
  var _selected = 0;
  var _reviewing = false;

  CrosswordPuzzle get puzzle => deck.puzzles[_round];
  int get selected => _selected;
  CrosswordEntry get entry => puzzle.entries[_selected];
  Map<(int, int), String> get fills => Map.unmodifiable(_fills);
  int get wordsRight => _right.fold(0, (a, b) => a + b);
  int get totalWords => deck.puzzles.fold(0, (n, p) => n + p.entries.length);

  late final List<String> keyboard = () {
    final letters = {
      for (final p in deck.puzzles) ...p.solution.values,
      if (deck.language == WordLanguage.english)
        ...'abcdefghijklmnopqrstuvwxyz'.characters,
    }.toList()..sort();
    return List<String>.unmodifiable(letters);
  }();

  bool entryRight(CrosswordEntry e) => [
    for (final (i, cell) in e.cells.indexed) _fills[cell] == e.letters[i],
  ].every((ok) => ok);

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && puzzle.entries.every(entryRight);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * wordsRight / totalWords).round();

  @override
  bool canApply(String action) {
    if (action.characters.length != 1) return false;
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing) return false;
    if (action == checkAction) {
      return puzzle.solution.keys.every(_fills.containsKey);
    }
    if (action == deleteAction) return entry.cells.any(_fills.containsKey);
    final digit = action.codeUnitAt(0) - 48;
    if (digit >= 0 && digit <= 9) return digit < puzzle.entries.length;
    return keyboard.contains(action) &&
        entry.cells.any((c) => !_fills.containsKey(c));
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _selected = 0;
        _fills.clear();
        _reviewing = false;
      case checkAction:
        _right.add(puzzle.entries.where(entryRight).length);
        _reviewing = true;
      case deleteAction:
        _fills.remove(entry.cells.lastWhere(_fills.containsKey));
      default:
        final digit = action.codeUnitAt(0) - 48;
        if (digit >= 0 && digit <= 9) {
          _selected = digit;
        } else {
          _fills[entry.cells.firstWhere((c) => !_fills.containsKey(c))] =
              action;
        }
    }
    return true;
  }
}
