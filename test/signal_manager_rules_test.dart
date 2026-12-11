import 'package:cognivia/games/multitasking/signal_manager_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent answer: scans the priority list for the first lit signal.
RushCategory winner(SignalItem item) {
  for (final p in item.priority) {
    if (item.slots.contains(p)) return p;
  }
  throw StateError('no signal');
}

void main() {
  test('3,000 seeded decks have balanced winners decided by priority', () {
    for (final tier in SignalManagerTier.values) {
      var multi = 0, items = 0;
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = SignalManagerDeck(seed: seed * 157, tier: tier);
        final repeat = SignalManagerDeck(seed: seed * 157, tier: tier);
        expect(deck.blocks, hasLength(tier.blocks));
        for (final (b, block) in deck.blocks.indexed) {
          expect(block, hasLength(tier.items));
          final counts = List.filled(4, 0);
          for (final (i, item) in block.indexed) {
            expect(item.slots, repeat.blocks[b][i].slots);
            expect(item.priority, block.first.priority);
            expect(item.priority.toSet(), hasLength(4));
            expect(item.slots, hasLength(3));
            final lit = item.slots.whereType<RushCategory>().toList();
            expect(lit, isNotEmpty);
            expect(lit.length, lessThanOrEqualTo(tier.maxSignals));
            expect(lit.toSet(), hasLength(lit.length));
            expect(item.answerIndex, winner(item).index);
            counts[item.answerIndex]++;
            items++;
            if (lit.length > 1) multi++;
          }
          expect(
            counts.reduce((a, b) => a > b ? a : b) -
                counts.reduce((a, b) => a < b ? a : b),
            lessThanOrEqualTo(1),
          );
        }
      }
      if (tier.maxSignals == 1) {
        expect(multi, 0);
      } else {
        // Many items show competing signals.
        expect(multi / items, greaterThan(0.3));
      }
    }
  });

  test('timed runs record answers and timeouts separately', () {
    final deck = SignalManagerDeck(seed: 61, tier: SignalManagerTier.advanced);
    final run = SignalManagerRun(deck, TimedChoiceMode.timed);
    expect(run.apply(SignalManagerRun.showAction), isTrue);
    var answered = 0;
    while (!run.complete) {
      if (run.reviewing) {
        expect(run.apply(SignalManagerRun.advanceAction), isTrue);
        expect(run.apply(SignalManagerRun.showAction), isTrue);
        continue;
      }
      final item = run.problem;
      if (answered == 1) {
        expect(run.apply(SignalManagerRun.expireAction), isTrue);
      } else {
        final choice = answered == 0
            ? (winner(item).index + 1) % 4
            : winner(item).index;
        expect(run.apply(SignalManagerRun.answerAction(choice)), isTrue);
      }
      answered++;
    }
    expect(run.wrong, 1);
    expect(run.timeouts, 1);
    expect(run.correctCount, run.questionCount - 2);
  });
}
