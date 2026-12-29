import 'package:characters/characters.dart';

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'four_groups_content.dart';
import 'four_groups_rules.dart';
import 'word_builder_rules.dart';

/// Theme Search: find the four words of a theme hidden in a letter grid.
enum ThemeSearchTier {
  starter(6, false, false, 2),
  standard(7, true, false, 2),
  advanced(8, true, true, 3);

  const ThemeSearchTier(this.side, this.diagonal, this.backwards, this.rounds);

  final int side;
  final bool diagonal;
  final bool backwards;
  final int rounds;

  List<(int, int)> get directions => [
    (0, 1),
    (1, 0),
    if (diagonal) ...[(1, 1), (-1, 1)],
    if (backwards) ...[(0, -1), (-1, 0), (-1, -1), (1, -1)],
  ];
}

final class HiddenWord {
  HiddenWord._(this.word, this.shown, List<int> cells)
    : cells = List.unmodifiable(cells);

  /// Letters as placed (spaces removed).
  final String word;

  /// The word as written in the theme list.
  final String shown;
  final List<int> cells;
}

final class ThemeSearchBoard {
  ThemeSearchBoard._(
    this.side,
    this.theme,
    List<String> letters,
    List<HiddenWord> words,
  ) : letters = List.unmodifiable(letters),
      words = List.unmodifiable(words);

  final int side;
  final String theme;
  final List<String> letters;
  final List<HiddenWord> words;

  /// The cells on the straight line from [a] to [b], or null.
  List<int>? line(int a, int b) {
    final dr = b ~/ side - a ~/ side, dc = b % side - a % side;
    if (a == b || !(dr == 0 || dc == 0 || dr.abs() == dc.abs())) return null;
    final steps = dr.abs() > dc.abs() ? dr.abs() : dc.abs();
    final sr = dr.sign, sc = dc.sign;
    return [for (var i = 0; i <= steps; i++) a + (sr * side + sc) * i];
  }
}

final class ThemeSearchDeck {
  ThemeSearchDeck({
    required int seed,
    required ThemeSearchTier tier,
    required this.language,
  }) : boards = _generate(seed, tier, language);

  ThemeSearchDeck.practice(this.language)
    : boards = List.unmodifiable([_practice(language)]);

  /// The first small board whose words all find a place; in some languages
  /// the first try leaves no room for the last one.
  static ThemeSearchBoard _practice(WordLanguage language) {
    for (final side in const [5, 6]) {
      for (final theme in _themes(language, side)) {
        for (var seed = 3; seed < 13; seed++) {
          final board = _place(
            theme,
            ThemeSearchTier.starter,
            language,
            SeededRandom(seed),
            side: side,
          );
          if (board != null) return board;
        }
      }
    }
    throw StateError('No practice board in ${language.name}');
  }

  static const gameId = 'LAN23';
  static const generatorVersion = 6;
  static const maxSeed = SeededRandom.maxSeed;

  final WordLanguage language;
  final List<ThemeSearchBoard> boards;

  static String squash(String w) => w.toLowerCase().replaceAll(' ', '');

  /// Themes whose four words all fit in a grid of [side].
  static List<FourGroup> _themes(WordLanguage language, int side) => [
    for (final puzzle in FourGroupsDeck.content(language))
      for (final group in puzzle)
        if (group.words.every(
          (w) =>
              squash(w).characters.length <= side &&
              squash(w).characters.length >= 2,
        ))
          group,
  ];

  static List<ThemeSearchBoard> _generate(
    int seed,
    ThemeSearchTier tier,
    WordLanguage language,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final themes = _themes(language, tier.side);
    random.shuffle(themes);
    final boards = <ThemeSearchBoard>[];
    for (final theme in themes) {
      if (boards.length == tier.rounds) break;
      // Two puzzles may share a theme name; show each theme once per run.
      if (boards.any((b) => b.theme == theme.name)) continue;
      final board = _place(theme, tier, language, random);
      if (board != null) boards.add(board);
    }
    if (boards.length < tier.rounds) {
      throw StateError('No theme boards for $language $tier.');
    }
    return List.unmodifiable(boards);
  }

  static ThemeSearchBoard? _place(
    FourGroup theme,
    ThemeSearchTier tier,
    WordLanguage language,
    SeededRandom random, {
    int? side,
  }) {
    final n = side ?? tier.side;
    for (var attempt = 0; attempt < 30; attempt++) {
      final cells = List<String?>.filled(n * n, null);
      final placed = <HiddenWord>[];
      final words = [...theme.words]
        ..sort((a, b) => squash(b).length.compareTo(squash(a).length));
      for (final shown in words) {
        final letters = squash(shown).characters.toList();
        final options = <List<int>>[];
        for (var start = 0; start < n * n; start++) {
          for (final (dr, dc) in tier.directions) {
            final r0 = start ~/ n, c0 = start % n;
            final r1 = r0 + dr * (letters.length - 1);
            final c1 = c0 + dc * (letters.length - 1);
            if (r1 < 0 || r1 >= n || c1 < 0 || c1 >= n) continue;
            final path = [
              for (var i = 0; i < letters.length; i++)
                (r0 + dr * i) * n + c0 + dc * i,
            ];
            var ok = true;
            for (final (i, c) in path.indexed) {
              if (cells[c] != null && cells[c] != letters[i]) ok = false;
            }
            if (ok) options.add(path);
          }
        }
        if (options.isEmpty) break;
        final path = options[random.next(options.length)];
        for (final (i, c) in path.indexed) {
          cells[c] = letters[i];
        }
        placed.add(HiddenWord._(letters.join(), shown, path));
      }
      if (placed.length != theme.words.length) continue;
      final alphabet = {
        for (final w in theme.words) ...squash(w).characters,
        ...'abcdefghijklmnopqrstuvwxyz'.characters,
      }.toList()..sort();
      final letters = [
        for (final c in cells) c ?? alphabet[random.next(alphabet.length)],
      ];
      final board = ThemeSearchBoard._(n, theme.name, letters, placed);
      // Each word must appear exactly once, so a find is never ambiguous.
      if (placed.every((w) => _occurrences(board, w.word) == 1)) return board;
    }
    return null;
  }

  static int _occurrences(ThemeSearchBoard board, String word) {
    final letters = word.characters.toList();
    var count = 0;
    final n = board.side;
    for (var start = 0; start < n * n; start++) {
      for (final (dr, dc) in const [
        (0, 1),
        (1, 0),
        (1, 1),
        (-1, 1),
        (0, -1),
        (-1, 0),
        (-1, -1),
        (1, -1),
      ]) {
        var ok = true;
        for (var i = 0; i < letters.length && ok; i++) {
          final r = start ~/ n + dr * i, c = start % n + dc * i;
          ok =
              r >= 0 &&
              r < n &&
              c >= 0 &&
              c < n &&
              board.letters[r * n + c] == letters[i];
        }
        if (ok) count++;
      }
    }
    // A palindrome reads the same both ways along one line.
    return letters.join() == letters.reversed.join() ? count ~/ 2 : count;
  }
}

/// Single-character actions: a cell character ('0' is cell 0) starts or
/// ends a selection; ending it on a straight line through a hidden word
/// finds it. [finishAction] ends the board, [advanceAction] moves on.
final class ThemeSearchRun implements RoundRun {
  ThemeSearchRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const finishAction = '!';
  static const maxPicksPerBoard = 60;
  static String cellAction(int cell) => String.fromCharCode(48 + cell);

  final ThemeSearchDeck deck;
  final _found = <Set<int>>[];
  var _round = 0;
  var _picks = 0;
  var _reviewing = false;
  int? _anchor;
  bool? lastFind;

  ThemeSearchBoard get board => deck.boards[_round];
  int? get anchor => _anchor;
  Set<int> get found =>
      Set.unmodifiable(_round < _found.length ? _found[_round] : const {});
  int get foundTotal => _found.fold(0, (n, f) => n + f.length);
  int get totalWords => deck.boards.fold(0, (n, b) => n + b.words.length);

  @override
  int get round => _round;
  @override
  int get roundCount => deck.boards.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && found.length == board.words.length;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * foundTotal / totalWords).round();

  @override
  bool canApply(String action) {
    if (action.length != 1) return false;
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing) return false;
    if (action == finishAction) return true;
    final cell = action.codeUnitAt(0) - 48;
    return cell >= 0 &&
        cell < board.letters.length &&
        _picks < maxPicksPerBoard;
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
        _picks = 0;
        _anchor = null;
        _reviewing = false;
        lastFind = null;
      case finishAction:
        _anchor = null;
        _reviewing = true;
      default:
        _picks++;
        final cell = action.codeUnitAt(0) - 48;
        final anchor = _anchor;
        if (anchor == null) {
          _anchor = cell;
          break;
        }
        _anchor = null;
        if (anchor == cell) break;
        final line = board.line(anchor, cell);
        final hit = line == null
            ? -1
            : board.words.indexWhere(
                (w) =>
                    _listEquals(w.cells, line) ||
                    _listEquals(w.cells, line.reversed.toList()),
              );
        lastFind = hit >= 0 && !_found[_round].contains(hit);
        if (lastFind!) _found[_round].add(hit);
        if (_found[_round].length == board.words.length ||
            _picks >= maxPicksPerBoard) {
          _reviewing = true;
        }
    }
    return true;
  }

  static bool _listEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
