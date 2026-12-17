import 'package:characters/characters.dart';
import 'package:cognivia/games/language/four_groups_rules.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

void main() {
  test('content has four distinct words per group and no repeats', () {
    for (final language in FourGroupsDeck.languages) {
      final puzzles = FourGroupsDeck.content(language);
      // A year of dailies in English and Vietnamese; other languages grow.
      expect(
        puzzles.length,
        greaterThanOrEqualTo(
          language == WordLanguage.english ||
                  language == WordLanguage.vietnamese
              ? 365
              : 10,
        ),
      );
      for (final puzzle in puzzles) {
        expect(puzzle, hasLength(4));
        final words = <String>[];
        for (final group in puzzle) {
          expect(group.words, hasLength(4));
          expect(group.name.trim(), isNotEmpty);
          words.addAll(group.words.map((w) => w.toLowerCase()));
        }
        expect(words.toSet(), hasLength(16), reason: '$puzzle');
        for (final w in words) {
          // Precomposed Vietnamese only: no combining marks.
          expect(
            w.runes.any((r) => r >= 0x300 && r <= 0x36f),
            isFalse,
            reason: w,
          );
          expect(w.characters.length, lessThanOrEqualTo(14), reason: w);
        }
      }
    }
  });

  test('decks show each picked group word exactly once', () {
    for (final language in FourGroupsDeck.languages) {
      for (final tier in FourGroupsTier.values) {
        for (var seed = 1; seed <= seedsFor(language, 500); seed++) {
          final deck = FourGroupsDeck(
            seed: seed,
            tier: tier,
            language: language,
          );
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final p in deck.puzzles) {
            expect(p.groups, hasLength(tier.groups));
            final expected = [for (final g in p.groups) ...g.words]..sort();
            expect([...p.tiles]..sort(), expected);
          }
        }
      }
    }
  });

  test('guess outcomes follow an independent count of shared groups', () {
    for (final language in FourGroupsDeck.languages) {
      for (var seed = 1; seed <= seedsFor(language, 200); seed++) {
        final deck = FourGroupsDeck(
          seed: seed,
          tier: FourGroupsTier.standard,
          language: language,
        );
        final run = FourGroupsRun(deck, 4);
        final p = run.puzzle;
        // Three from group 0 plus one from group 1 is one away.
        int tileOf(String w) => p.tiles.indexOf(w);
        final pick = [
          ...p.groups[0].words.take(3).map(tileOf),
          tileOf(p.groups[1].words.first),
        ];
        for (final t in pick) {
          expect(run.apply(FourGroupsRun.tileAction(t)), isTrue);
        }
        expect(
          run.canApply(
            FourGroupsRun.tileAction(tileOf(p.groups[2].words.first)),
          ),
          isFalse,
        );
        run.apply(FourGroupsRun.submitAction);
        expect(run.lastGuess, FourGroupsGuess.oneAway);
        expect(run.mistakes, 1);
        for (var g = 0; g < 4; g++) {
          for (final w in p.groups[g].words) {
            run.apply(FourGroupsRun.tileAction(tileOf(w)));
          }
          run.apply(FourGroupsRun.submitAction);
          expect(run.lastGuess, FourGroupsGuess.found);
        }
        expect(run.reviewing, isTrue);
        expect(run.correct, isTrue);
        expect(run.points, 50);
        // Found words can no longer be picked.
        expect(run.canApply(FourGroupsRun.tileAction(0)), isFalse);
      }
    }
  });

  test('running out of mistakes ends the puzzle', () {
    final deck = FourGroupsDeck(
      seed: 9,
      tier: FourGroupsTier.advanced,
      language: WordLanguage.english,
    );
    final run = FourGroupsRun(deck, 3);
    final p = run.puzzle;
    int tileOf(String w) => p.tiles.indexOf(w);
    for (var i = 0; i < 3; i++) {
      for (final g in [0, 1, 2, 3]) {
        run.apply(FourGroupsRun.tileAction(tileOf(p.groups[g].words[i])));
      }
      run.apply(FourGroupsRun.submitAction);
      expect(run.lastGuess, FourGroupsGuess.wrong);
    }
    expect(run.reviewing, isTrue);
    expect(run.correct, isFalse);
  });
}
