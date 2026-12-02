import 'package:cognivia/games/attention/visual_filter_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks match the declared compound predicate and use distinct cards',
    () {
      for (final tier in VisualFilterTier.values) {
        final shapes = <Object>{};
        final textures = <Object>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = VisualFilterDeck(seed: seed, tier: tier);
          final duplicate = VisualFilterDeck(seed: seed, tier: tier);
          expect(deck.panels.length, tier.rounds);
          final joins = <FilterJoin>{};
          final excluded = <int>{};
          for (final (round, panel) in deck.panels.indexed) {
            final rule = panel.rule;
            joins.add(rule.join);
            if (rule.excluded case final count?) excluded.add(count);
            shapes.add(rule.shape);
            textures.add(rule.texture);
            expect(panel.tiles.length, tier.tiles);
            expect(panel.tiles.toSet().length, tier.tiles);
            expect(panel.tiles, duplicate.panels[round].tiles);
            final expected = <int>{};
            final acceptedTraits = <(bool, bool)>{};
            final variants = <(int, bool)>{};
            for (final (index, tile) in panel.tiles.indexed) {
              final satisfied =
                  (tile.shape == rule.shape ? 1 : 0) +
                  (tile.texture == rule.texture ? 1 : 0);
              final eligible =
                  rule.excluded != tile.quantity &&
                  switch (rule.join) {
                    FilterJoin.both => satisfied == 2,
                    FilterJoin.either => satisfied >= 1,
                    FilterJoin.exactlyOne => satisfied == 1,
                  };
              if (eligible) {
                expected.add(index);
                acceptedTraits.add((
                  tile.shape == rule.shape,
                  tile.texture == rule.texture,
                ));
              } else {
                variants.add((satisfied, tile.quantity == rule.excluded));
              }
            }
            expect(expected.length, tier.targets);
            expect(panel.matches, expected);
            expect(acceptedTraits, switch (rule.join) {
              FilterJoin.both => {(true, true)},
              FilterJoin.either => {(true, false), (false, true), (true, true)},
              FilterJoin.exactlyOne => {(true, false), (false, true)},
            });
            expect(variants, contains((0, false)));
            if (tier == VisualFilterTier.advanced) {
              expect(variants.any((mask) => mask.$1 > 0 && mask.$2), isTrue);
            }
          }
          expect(
            joins,
            tier == VisualFilterTier.starter
                ? {FilterJoin.both}
                : {FilterJoin.either, FilterJoin.exactlyOne},
          );
          expect(excluded.isEmpty, tier != VisualFilterTier.advanced);
        }
        expect(shapes.length, 4);
        expect(textures.length, 4);
      }
    },
  );

  test(
    'the exact-one practice prevents inclusion of both traits and excluded quantities',
    () {
      final run = VisualFilterRun(VisualFilterDeck.practice());
      expect(run.panel.matches, {1, 3});
      expect(run.apply(VisualFilterRun.advanceAction), isFalse);
      expect(run.apply('z'), isFalse);
      expect(run.apply('1'), isTrue);
      expect(run.apply('1'), isTrue);
      expect(run.picked, isEmpty);
      expect(run.apply('2'), isTrue);
      expect(run.apply('3'), isTrue);
      expect(run.apply(VisualFilterRun.checkAction), isTrue);
      expect(run.complete, isTrue);
      expect(run.correct, isFalse);
      expect((run.hits, run.misses, run.falseMarks, run.points), (1, 1, 1, 50));
      expect(run.apply(VisualFilterRun.checkAction), isFalse);
    },
  );
}
