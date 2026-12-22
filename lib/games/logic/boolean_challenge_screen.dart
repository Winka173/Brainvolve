import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'boolean_challenge_rules.dart';
import 'boolean_challenge_session.dart';

class BooleanChallengeScreen extends StatelessWidget {
  const BooleanChallengeScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final BooleanChallengeStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      BooleanChallengeRun,
      BooleanChallengeSession,
      BooleanChallengeConflict
    >(
      initialSeed: initialSeed,
      title: copy.booleanChallengeTitle,
      introduction: copy.booleanChallengeIntro,
      resultTitle: copy.booleanChallengeResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = BooleanChallengeTier.values[index];
        return copy.booleanChallengeScope(tier.rounds, tier.variables);
      },
      practice: () =>
          BooleanChallengeRun(const BooleanChallengeDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeBooleanChallenge,
        latest: store.latestBooleanChallenge,
        start: (seed, tier) => store.startBooleanChallenge(
          seed: seed,
          tier: BooleanChallengeTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveBooleanChallenge(session, action, activeMs: elapsed),
        saveTime: store.saveBooleanChallengeTime,
        discard: store.discardBooleanChallenge,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  BooleanChallengeRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  final steps = _operations(puzzle.expression).toList();
  final operators = steps
      .whereType<BooleanOperation>()
      .map((step) => step.operator)
      .toSet();
  final values = [
    for (var index = 0; index < puzzle.variables; index++)
      copy.booleanChallengeValue(
        _variable(index),
        _answer(copy, BooleanVariable(index).evaluate(puzzle.assignment)),
      ),
  ];
  final help = [
    if (operators.contains(BooleanOperator.xor)) copy.booleanChallengeXorHelp,
    if (operators.contains(BooleanOperator.implies))
      copy.booleanChallengeImpliesHelp,
  ].join(' ');
  final expected = copy.booleanChallengeExpected(
    _answer(copy, puzzle.answerIndex == 0),
  );
  // After the answer the expression opens up into its steps.
  final worked = [
    for (final step in steps)
      copy.booleanChallengeValue(
        _format(copy, step),
        _answer(copy, step.evaluate(puzzle.assignment)),
      ),
  ].join('\n');
  final given = values.join('  ·  ');
  return pickRound(
    context,
    ask: PlayAsk(
      copy.booleanChallengeQuestion,
      note: given,
      line: help.isEmpty ? null : help,
    ),
    right: PlayAsk(expected, note: given),
    wrong: PlayAsk(
      expected,
      note: copy.booleanChallengePicked(_answer(copy, run.selected == 0)),
      line: given,
    ),
    said: '$expected. $worked',
    board: PlayPick(
      run: run,
      buffered: false,
      send: act,
      count: 2,
      answer: puzzle.answerIndex,
      selected: run.selected,
      label: (index) => _answer(copy, index == 0),
      text: (index) => _answer(copy, index == 0),
      stimulus: PlayStimulus.text(
        run.reviewing ? worked : _format(copy, puzzle.expression),
        reserve: [worked],
      ),
    ),
  );
}

String _variable(int index) => String.fromCharCode(65 + index);

String _answer(AppLocalizations copy, bool value) =>
    value ? copy.booleanChallengeTrue : copy.booleanChallengeFalse;

String _symbol(AppLocalizations copy, BooleanOperator value) => switch (value) {
  BooleanOperator.and => copy.booleanChallengeAnd,
  BooleanOperator.or => copy.booleanChallengeOr,
  BooleanOperator.xor => copy.booleanChallengeXor,
  BooleanOperator.implies => copy.booleanChallengeImplies,
};

String _format(
  AppLocalizations copy,
  BooleanExpression expression,
) => switch (expression) {
  BooleanVariable(:final index) => _variable(index),
  BooleanNot(:final child) =>
    '${copy.booleanChallengeNot} ${_format(copy, child)}',
  BooleanOperation(:final operator, :final left, :final right) =>
    '(${_format(copy, left)} ${_symbol(copy, operator)} ${_format(copy, right)})',
};

Iterable<BooleanExpression> _operations(BooleanExpression expression) sync* {
  switch (expression) {
    case BooleanVariable():
      break;
    case BooleanNot(:final child):
      yield* _operations(child);
      yield expression;
    case BooleanOperation(:final left, :final right):
      yield* _operations(left);
      yield* _operations(right);
      yield expression;
  }
}
