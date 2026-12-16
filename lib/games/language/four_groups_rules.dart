import '../../content/content_index.dart';
import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'four_groups_content.dart';
import 'four_groups_extra_en.dart';
import 'four_groups_extra_vi.dart';
import 'four_groups_more_en.dart';
import 'four_groups_more_vi.dart';
import 'word_builder_rules.dart';

/// Four Groups: sort the words into groups of four that share something.
enum FourGroupsTier {
  starter(3, 4, 2),
  standard(4, 4, 2),
  advanced(4, 3, 3);

  const FourGroupsTier(this.groups, this.mistakes, this.rounds);

  /// Groups per puzzle (each of four words).
  final int groups;

  /// Wrong guesses allowed per puzzle.
  final int mistakes;
  final int rounds;
}

final class FourGroupsPuzzle {
  FourGroupsPuzzle._(List<FourGroup> groups, List<String> tiles)
    : groups = List.unmodifiable(groups),
      tiles = List.unmodifiable(tiles);

  final List<FourGroup> groups;

  /// The words in the order they are shown.
  final List<String> tiles;

  int groupOf(String word) => groups.indexWhere((g) => g.words.contains(word));
}

final class FourGroupsDeck {
  FourGroupsDeck({
    required int seed,
    required FourGroupsTier tier,
    required this.language,
  }) : puzzles = _generate(seed, tier, language);

  FourGroupsDeck.practice(this.language)
    : puzzles = List.unmodifiable([
        FourGroupsPuzzle._(
          content(language).first.take(2).toList(),
          [for (final g in content(language).first.take(2)) ...g.words]..sort(),
        ),
      ]);

  static const gameId = 'LAN18';
  static const generatorVersion = 2;
  static const maxSeed = SeededRandom.maxSeed;

  final WordLanguage language;
  final List<FourGroupsPuzzle> puzzles;

  static List<FourGroupsPuzzleContent> content(WordLanguage language) =>
      _content[language] ??= List.unmodifiable(switch (language) {
        WordLanguage.english => [
          ...fourGroupsEnglish,
          ...fourGroupsMoreEnglish,
          ...parseFourGroups(fourGroupsExtraEnglish),
          ...parseFourGroups(addedText(language, ContentKey.groups) ?? ''),
        ],
        WordLanguage.vietnamese => [
          ...fourGroupsVietnamese,
          ...fourGroupsMoreVietnamese,
          ...parseFourGroups(fourGroupsExtraVietnamese),
          ...parseFourGroups(addedText(language, ContentKey.groups) ?? ''),
        ],
        _ => parseFourGroups(contentText(language, ContentKey.groups) ?? ''),
      });

  static final _content = <WordLanguage, List<FourGroupsPuzzleContent>>{};

  /// Languages with Four Groups puzzles.
  static List<WordLanguage> get languages => [
    for (final language in WordLanguage.values)
      if (content(language).length >= 10) language,
  ];

  static List<FourGroupsPuzzle> _generate(
    int seed,
    FourGroupsTier tier,
    WordLanguage language,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final order = List.generate(content(language).length, (i) => i);
    random.shuffle(order);
    return List.unmodifiable([
      for (final index in order.take(tier.rounds))
        () {
          final groups = [...content(language)[index]];
          random.shuffle(groups);
          final picked = groups.take(tier.groups).toList();
          final tiles = [for (final g in picked) ...g.words];
          random.shuffle(tiles);
          return FourGroupsPuzzle._(picked, tiles);
        }(),
    ]);
  }
}

enum FourGroupsGuess { found, oneAway, wrong }

/// Single-character actions: a tile letter ('A' is tile 0) toggles it,
/// [submitAction] checks four selected words, [advanceAction] moves on.
final class FourGroupsRun implements RoundRun {
  FourGroupsRun(this.deck, this.mistakesAllowed);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const submitAction = '.';
  static String tileAction(int tile) => String.fromCharCode(65 + tile);

  final FourGroupsDeck deck;
  final int mistakesAllowed;
  final _found = <List<int>>[];
  final _mistakes = <int>[];
  final _selected = <int>[];
  var _round = 0;
  var _reviewing = false;
  FourGroupsGuess? lastGuess;

  FourGroupsPuzzle get puzzle => deck.puzzles[_round];

  /// Group indexes found on this puzzle, in the order found.
  List<int> get found =>
      List.unmodifiable(_round < _found.length ? _found[_round] : const []);
  int get mistakes => _round < _mistakes.length ? _mistakes[_round] : 0;
  List<int> get selected => List.unmodifiable(_selected);
  int get groupsFound => _found.fold(0, (sum, f) => sum + f.length);

  bool _inFound(int tile) => found.contains(puzzle.groupOf(puzzle.tiles[tile]));

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && found.length == puzzle.groups.length;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points {
    var sum = 0.0;
    for (var i = 0; i < _found.length; i++) {
      sum += _found[i].length / deck.puzzles[i].groups.length;
    }
    return (100 * sum / roundCount).round();
  }

  @override
  bool canApply(String action) {
    if (action.length != 1) return false;
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing) return false;
    if (action == submitAction) return _selected.length == 4;
    final tile = action.codeUnitAt(0) - 65;
    if (tile < 0 || tile >= puzzle.tiles.length || _inFound(tile)) {
      return false;
    }
    return _selected.contains(tile) || _selected.length < 4;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    while (_found.length <= _round) {
      _found.add([]);
      _mistakes.add(0);
    }
    switch (action) {
      case advanceAction:
        _round++;
        _selected.clear();
        _reviewing = false;
        lastGuess = null;
      case submitAction:
        final groups = [
          for (final t in _selected) puzzle.groupOf(puzzle.tiles[t]),
        ];
        final counts = <int, int>{};
        for (final g in groups) {
          counts.update(g, (n) => n + 1, ifAbsent: () => 1);
        }
        final best = counts.values.reduce((a, b) => a > b ? a : b);
        if (best == 4) {
          _found[_round].add(groups.first);
          lastGuess = FourGroupsGuess.found;
        } else {
          _mistakes[_round]++;
          lastGuess = best == 3
              ? FourGroupsGuess.oneAway
              : FourGroupsGuess.wrong;
        }
        _selected.clear();
        if (_found[_round].length == puzzle.groups.length ||
            _mistakes[_round] >= mistakesAllowed) {
          _reviewing = true;
        }
      default:
        final tile = action.codeUnitAt(0) - 65;
        if (!_selected.remove(tile)) _selected.add(tile);
    }
    return true;
  }
}
