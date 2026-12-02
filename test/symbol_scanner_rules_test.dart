import 'package:cognivia/games/attention/symbol_scanner_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks prove exact matches, blank lines and distractor similarity',
    () {
      for (final tier in SymbolScannerTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = SymbolScannerDeck(seed: seed, tier: tier);
          expect(deck.panels, hasLength(tier.rounds));
          expect(
            deck.panels.map((panel) => panel.cue).toSet(),
            hasLength(tier.rounds),
          );
          for (final panel in deck.panels) {
            expect(panel.lines, hasLength(tier.quota.length));
            expect(
              panel.lines.map((line) => line.matches.length),
              unorderedEquals(tier.quota),
            );
            for (final line in panel.lines) {
              final matches = <int>{};
              var close = 0;
              for (final (index, glyph) in line.glyphs.indexed) {
                final shape = glyph.shape.index == panel.cue.shape.index;
                final detail = glyph.detail.index == panel.cue.detail.index;
                if (shape && detail) matches.add(index);
                if (shape != detail) close++;
              }
              expect(line.glyphs, hasLength(tier.density));
              expect(line.matches, matches);
              final filler = tier.density - matches.length;
              final expectedClose = switch (tier) {
                SymbolScannerTier.starter => (filler + 1) ~/ 2,
                SymbolScannerTier.standard => filler - filler ~/ 3,
                SymbolScannerTier.advanced => filler,
              };
              expect(close, expectedClose);
            }
          }
        }
      }
    },
  );

  test(
    'closed lines never expose editable marks and F1 accounts for false marks',
    () {
      final run = SymbolScannerRun(
        SymbolScannerDeck.practice(),
        SymbolScannerMode.selfPaced,
      );
      expect(run.apply('0'), isFalse);
      for (final action in '~013++'.split('')) {
        expect(run.apply(action), isTrue);
      }
      expect(run.complete, isTrue);
      expect(run.hits, 2);
      expect(run.mistakes, 1);
      expect(run.missed, 0);
      expect(run.points, 80);
      expect(run.panelReview.first.picked, {0, 1, 3});
      expect(run.panelReview.last.matches, isEmpty);
    },
  );

  test('graded inputs at the exact deadline are excluded', () {
    final run = SymbolScannerRun(
      SymbolScannerDeck.practice(),
      SymbolScannerMode.timed,
    );
    expect(run.applyAt('~', 50), isTrue);
    expect(run.applyAt('0', 7549), isTrue);
    expect(run.applyAt('3', 7550), isFalse);
    expect(run.applyAt('+', 7550), isTrue);
    expect(run.currentLine, 1);
    expect(run.remainingMs, 7500);
    expect(run.panelReview.first.picked, {0});
    expect(run.hits, 1);
    expect(run.missed, 1);
  });
}
