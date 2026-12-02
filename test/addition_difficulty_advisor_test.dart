import 'package:cognivia/games/math/addition_difficulty_advisor.dart';
import 'package:cognivia/games/math/quick_addition_rules.dart';
import 'package:cognivia/games/math/quick_addition_session.dart';
import 'package:flutter_test/flutter_test.dart';

AdditionSession completed(int seed, AdditionTier tier, int correct) {
  final questions = AdditionDeck.generate(seed: seed, tier: tier).questions;
  return AdditionSession(
    id: seed.toRadixString(16).padLeft(32, '0'),
    seed: seed,
    tier: tier,
    answers: [
      for (final (index, question) in questions.indexed)
        index < correct ? question.answer : null,
    ],
    completedMs: 1796176800000 + seed,
  );
}

void main() {
  const advisor = AdditionDifficultyAdvisor();

  test('promotion needs three distinct strong decks at one tier', () {
    final first = completed(13, AdditionTier.starter, 11);
    final second = completed(12, AdditionTier.starter, 12);
    final third = completed(11, AdditionTier.starter, 11);
    expect(advisor.recommend([first, second]), isNull);
    expect(advisor.recommend([first, first, second]), isNull);
    expect(
      advisor.recommend([
        first,
        second,
        completed(10, AdditionTier.starter, 10),
      ]),
      isNull,
    );
    expect(
      advisor.recommend([
        first,
        second,
        completed(12, AdditionTier.standard, 16),
        third,
      ]),
      isNull,
    );
    expect(advisor.recommend([first, second, third]), (
      tier: AdditionTier.standard,
      recovering: false,
      sessions: 3,
    ));
    final incomplete = AdditionSession(
      id: 'f' * 32,
      seed: 15,
      tier: AdditionTier.starter,
      answers: List<int?>.filled(11, null),
    );
    expect(advisor.recommend([incomplete, first, second]), isNull);
    expect(
      advisor.recommend([
        for (final seed in [17, 16, 15])
          completed(seed, AdditionTier.advanced, 20),
      ]),
      isNull,
    );
  });

  test('recovery is adjacent and requires two distinct low-accuracy decks', () {
    final first = completed(23, AdditionTier.standard, 8);
    final second = completed(22, AdditionTier.standard, 0);
    expect(advisor.recommend([first]), isNull);
    expect(advisor.recommend([first, first]), isNull);
    expect(
      advisor.recommend([first, completed(21, AdditionTier.standard, 9)]),
      isNull,
    );
    expect(advisor.recommend([first, second]), (
      tier: AdditionTier.starter,
      recovering: true,
      sessions: 2,
    ));
    expect(
      advisor.recommend([
        completed(21, AdditionTier.starter, 2),
        completed(20, AdditionTier.starter, 0),
      ]),
      isNull,
    );
  });
}
