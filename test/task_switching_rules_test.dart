import 'package:cognivia/games/multitasking/task_switching_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks have exact switch counts and two independently gradeable rules',
    () {
      for (final tier in SwitchingTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final first = SwitchingDeck(seed: seed, tier: tier);
          final second = SwitchingDeck(seed: seed, tier: tier);
          expect(first.puzzles, second.puzzles);
          expect(first.puzzles, hasLength(tier.rounds));
          expect(
            first.puzzles.map((question) => question.number).toSet(),
            hasLength(tier.rounds),
          );
          expect(
            first.puzzles.where((question) => question.switched),
            hasLength(tier.switches),
          );
          expect(
            first.puzzles.map((question) => question.rule).toSet(),
            SwitchingRule.values.toSet(),
          );
          for (final (index, question) in first.puzzles.indexed) {
            expect(question.number, inInclusiveRange(1, 19));
            expect(question.number, isNot(10));
            expect(
              question.switched,
              index > 0 && question.rule != first.puzzles[index - 1].rule,
            );
            final expected = question.rule == SwitchingRule.parity
                ? question.number % 2
                : (question.number > 10 ? 1 : 0);
            expect(question.answerIndex, expected);
          }
        }
      }
    },
  );

  test('switch and repeat correct counts are distinct and replayable', () {
    expect(
      () => SwitchingDeck(seed: 0, tier: SwitchingTier.starter),
      throwsArgumentError,
    );
    final practice = SwitchingRun(const SwitchingDeck.practice());
    expect(practice.puzzle.rule, SwitchingRule.parity);
    expect(practice.answer(1), isTrue);
    expect(practice.advance(), isTrue);
    expect(practice.puzzle.rule, SwitchingRule.magnitude);
    expect(practice.answer(0), isTrue);
    expect(practice.complete, isTrue);

    final run = SwitchingRun(
      SwitchingDeck(seed: 17, tier: SwitchingTier.starter),
    );
    for (var round = 0; round < run.roundCount; round++) {
      final question = run.puzzle;
      final answer = question.switched
          ? question.answerIndex
          : 1 - question.answerIndex;
      expect(run.answer(answer), isTrue);
      expect(run.answer(answer), isFalse);
      if (!run.complete) expect(run.advance(), isTrue);
    }
    expect(run.switchCorrect, SwitchingTier.starter.switches);
    expect(run.switchTotal, 4);
    expect(run.repeatCorrect, 0);
    expect(run.repeatTotal, 6);
    expect(run.points, 40);
  });
}
