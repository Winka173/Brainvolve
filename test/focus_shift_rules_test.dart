import 'package:cognivia/games/attention/focus_shift_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks have exact switches, one target and one previous-rule lure',
    () {
      for (final tier in FocusShiftTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = FocusShiftDeck(seed: seed, tier: tier);
          expect(deck.trials, hasLength(tier.rounds));
          expect(
            deck.trials.where((trial) => trial.switched),
            hasLength(tier.switches),
          );
          expect(
            deck.trials.map((trial) => trial.current.rule).toSet(),
            hasLength(tier.rules),
          );
          for (final (index, trial) in deck.trials.indexed) {
            expect(trial.cards.toSet(), hasLength(tier.cards));
            final results = [
              for (final (index, card) in trial.cards.indexed)
                if (_applies(card, trial.current)) index,
            ];
            expect(results, [trial.answerIndex]);
            expect(
              trial.old,
              index == 0 ? null : deck.trials[index - 1].current,
            );
            final previous = trial.old;
            if (previous != null && previous.rule != trial.current.rule) {
              final interference = trial.cards.where(
                (card) => _applies(card, previous),
              );
              expect(interference, hasLength(1));
              expect(
                interference.single,
                isNot(trial.cards[trial.answerIndex]),
              );
            }
          }
        }
      }
    },
  );

  test(
    'the former criterion is a real lure and results separate switch errors',
    () {
      final run = FocusShiftRun(FocusShiftDeck.practice());
      expect(run.answer(1), isTrue);
      expect(run.correct, isTrue);
      expect(run.advance(), isTrue);
      expect(run.puzzle.switched, isTrue);
      expect(run.answer(2), isTrue);
      expect(run.correct, isFalse);
      expect(run.complete, isTrue);
      expect(run.switchedTotal, 1);
      expect(run.switchedCorrect, 0);
      expect(run.steadyTotal, 1);
      expect(run.steadyCorrect, 1);
      expect(run.points, 50);
    },
  );
}

bool _applies(FocusShiftCard card, FocusCriterion criterion) {
  final attributes = [
    card.shape.index,
    card.texture.index,
    card.quantity,
    card.frame,
  ];
  return attributes[criterion.rule.index] == criterion.value;
}
