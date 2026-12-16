import 'package:characters/characters.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/language/word_grid_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

/// Independent oracle: can [word] be traced through touching, unused cells?
bool _oracle(List<String> letters, int side, String word) {
  final target = word.characters.toList();
  bool walk(int at, int index, List<bool> used) {
    if (letters[at] != target[index]) return false;
    if (index + 1 == target.length) return true;
    used[at] = true;
    final r = at ~/ side, c = at % side;
    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        final nr = r + dr, nc = c + dc;
        if ((dr == 0 && dc == 0) ||
            nr < 0 ||
            nc < 0 ||
            nr >= side ||
            nc >= side) {
          continue;
        }
        final next = nr * side + nc;
        if (!used[next] && walk(next, index + 1, used)) {
          used[at] = false;
          return true;
        }
      }
    }
    used[at] = false;
    return false;
  }

  for (var start = 0; start < letters.length; start++) {
    if (walk(start, 0, List.filled(letters.length, false))) return true;
  }
  return false;
}

void main() {
  test('every board lists exactly the traceable lexicon words', () {
    for (final language in WordGridDeck.languages) {
      final lexicon = WordBoard.lexicon(language);
      for (final tier in WordGridTier.values) {
        for (var seed = 1; seed <= seedsFor(language, 500); seed++) {
          final deck = WordGridDeck(seed: seed, tier: tier, language: language);
          expect(deck.boards, hasLength(tier.rounds));
          for (final board in deck.boards) {
            expect(board.letters, hasLength(tier.side * tier.side));
            final expected = {
              for (final w in lexicon)
                if (w.characters.length >= tier.minimum(language) &&
                    _oracle(board.letters, tier.side, w))
                  w,
            };
            expect(board.words, expected, reason: '$language $tier $seed');
            expect(board.words.length, greaterThanOrEqualTo(tier.goal * 2));
          }
        }
      }
    }
  });

  test('the same seed gives the same boards', () {
    final a = WordGridDeck(
      seed: 77,
      tier: WordGridTier.standard,
      language: WordLanguage.english,
    );
    final b = WordGridDeck(
      seed: 77,
      tier: WordGridTier.standard,
      language: WordLanguage.english,
    );
    expect(
      a.boards.map((x) => x.letters.join()),
      b.boards.map((x) => x.letters.join()),
    );
  });

  test('traces accept board words once and reject broken paths', () {
    for (final language in WordGridDeck.languages) {
      final deck = WordGridDeck.practice(language);
      expect(deck.boards.single.words, isNotEmpty);
      final run = WordGridRun(deck, WordGridTier.starter);
      final board = run.board;
      final word = board.words.first;
      // Find a path for the word with the oracle's rules.
      List<int>? path;
      final letters = word.characters.toList();
      bool walk(List<int> at) {
        if (at.length == letters.length) {
          path = [...at];
          return true;
        }
        for (var next = 0; next < board.letters.length; next++) {
          if (!at.contains(next) &&
              board.letters[next] == letters[at.length] &&
              (at.isEmpty || board.adjacent(at.last, next)) &&
              walk([...at, next])) {
            return true;
          }
        }
        return false;
      }

      expect(walk([]), isTrue);
      for (final cell in path!) {
        expect(run.apply(WordGridRun.cellAction(cell)), isTrue);
      }
      expect(run.apply(WordGridRun.submitAction), isTrue);
      expect(run.lastTrace, WordGridTrace.accepted);
      for (final cell in path!) {
        run.apply(WordGridRun.cellAction(cell));
      }
      run.apply(WordGridRun.submitAction);
      expect(run.lastTrace, WordGridTrace.repeated);
      // A cell that does not touch the trace is refused.
      expect(run.apply(WordGridRun.cellAction(0)), isTrue);
      expect(run.canApply(WordGridRun.cellAction(8)), isFalse);
      expect(run.canApply(WordGridRun.cellAction(0)), isFalse);
      expect(run.apply(WordGridRun.clearAction), isTrue);
      expect(run.pending, isEmpty);
      expect(run.apply(WordGridRun.finishAction), isTrue);
      expect(run.complete, isTrue);
      expect(run.points, (100 * (1 / WordGridTier.starter.goal)).round());
    }
  });

  test('trace count per board is bounded', () {
    final run = WordGridRun(
      WordGridDeck(
        seed: 3,
        tier: WordGridTier.starter,
        language: WordLanguage.english,
      ),
      WordGridTier.starter,
    );
    for (var i = 0; i < WordGridRun.maxTracesPerBoard; i++) {
      run.apply(WordGridRun.cellAction(0));
      run.apply(WordGridRun.submitAction);
    }
    expect(run.reviewing, isTrue);
    expect(run.canApply(WordGridRun.cellAction(1)), isFalse);
  });
}
