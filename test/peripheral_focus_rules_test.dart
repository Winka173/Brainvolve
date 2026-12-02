import 'package:cognivia/games/attention/peripheral_focus_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks have exact, balanced matches across declared screen zones',
    () {
      for (final tier in PeripheralFocusTier.values) {
        final sequenceVariety = <String>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = PeripheralFocusDeck(seed: seed, tier: tier);
          final duplicate = PeripheralFocusDeck(seed: seed, tier: tier);
          final distribution = {for (final zone in tier.zones) zone: 0};
          final sequence = <String>[];
          expect(deck.panels.length, tier.rounds);
          for (final (index, panel) in deck.panels.indexed) {
            expect(panel.cells.keys, orderedEquals(tier.zones));
            expect(panel.cells.containsKey(4), isFalse);
            expect(panel.cells, duplicate.panels[index].cells);
            expect(panel.target, duplicate.panels[index].target);
            final found = <int>{};
            final kinds = <(bool, bool)>{};
            for (final cell in panel.cells.entries) {
              final equalShape = cell.value.shape == panel.target.shape;
              final equalTexture = cell.value.texture == panel.target.texture;
              if (equalShape && equalTexture) {
                found.add(cell.key);
                distribution.update(cell.key, (count) => count + 1);
              } else {
                kinds.add((equalShape, equalTexture));
              }
            }
            expect(found.length, tier.targets);
            expect(found, panel.signalZones);
            expect(kinds, {(true, false), (false, true), (false, false)});
            sequence.add(found.join(','));
          }
          final frequencies = distribution.values.toList()..sort();
          expect(frequencies.last - frequencies.first, lessThanOrEqualTo(1));
          sequenceVariety.add(sequence.join('/'));
        }
        expect(sequenceVariety.length, greaterThan(100));
      }
    },
  );

  test(
    'marks are concealed until entry and score only the exact submitted set',
    () {
      final run = PeripheralFocusRun(
        PeripheralFocusDeck.practice(),
        PeripheralFocusMode.timed,
      );
      const show = PeripheralFocusRun.showAction;
      const hide = PeripheralFocusRun.hideAction;
      const check = PeripheralFocusRun.checkAction;
      expect(run.apply('5'), isFalse);
      expect(run.applyAt(show, 1000), isTrue);
      expect(run.apply('5'), isFalse);
      expect(run.applyAt(hide, 6299), isFalse);
      run.activeMs = 2400;
      expect(run.remainingMs, 3900);
      expect(run.applyAt(hide, 6300), isTrue);
      expect(run.apply('4'), isFalse);
      expect(run.apply('5'), isTrue);
      expect(run.apply('5'), isTrue);
      expect(run.marked, isEmpty);
      expect(run.apply('1'), isTrue);
      expect(run.apply('5'), isTrue);
      expect(run.apply(check), isTrue);
      expect(run.complete, isTrue);
      expect(run.correct, isFalse);
      expect((run.hits, run.misses, run.falseMarks, run.points), (1, 0, 1, 0));
      expect(run.apply('1'), isFalse);
    },
  );
}
