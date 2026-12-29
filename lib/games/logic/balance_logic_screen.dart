import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'balance_logic_rules.dart';
import 'balance_logic_session.dart';

class BalanceLogicScreen extends StatelessWidget {
  const BalanceLogicScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final BalanceLogicStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      BalanceLogicRun,
      BalanceLogicSession,
      BalanceLogicConflict
    >(
      initialSeed: initialSeed,
      title: copy.balanceLogicTitle,
      introduction: copy.balanceLogicIntro,
      resultTitle: copy.balanceLogicResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = BalanceLogicTier.values[index];
        return copy.balanceLogicScope(
          tier.rounds,
          tier.symbols,
          tier.maxWeight,
        );
      },
      practice: () => BalanceLogicRun(const BalanceLogicDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeBalanceLogic,
        latest: store.latestBalanceLogic,
        start: (seed, tier) => store.startBalanceLogic(
          seed: seed,
          tier: BalanceLogicTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveBalanceLogic(session, action, activeMs: elapsed),
        saveTime: store.saveBalanceLogicTime,
        discard: store.discardBalanceLogic,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  BalanceLogicRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final target = _symbol(puzzle.target);
  final scales = puzzle.equations.length;
  final ask = PlayAsk(
    copy.balanceLogicPrompt(target),
    // With few scales there is room to say how they work.
    note: scales < 4 ? copy.balanceLogicInstructions : null,
  );
  final review = PlayAsk(
    copy.balanceLogicExpected(
      target,
      copy.balanceLogicUnits(puzzle.weights[puzzle.target]),
    ),
    note: [
      for (final (index, weight) in puzzle.weights.indexed)
        copy.balanceLogicSolvedWeight(_symbol(index), weight),
    ].join(' · '),
  );
  final pick = PlayPick(
    run: run,
    count: puzzle.options.length,
    answer: puzzle.answerIndex,
    selected: run.selected,
    send: act,
    label: (index) => copy.balanceLogicUnits(puzzle.options[index]),
    content: (index, ink) =>
        FigureText('${puzzle.options[index]}', ink, size: 60),
    pad: .06,
    minAspect: .5,
    maxAspect: .9,
    share: scales > 2 ? .66 : .56,
    stimulus: PlayStimulus(
      least: scales * (scales > 3 ? 68 : 84) + 16,
      aspect: scales > 2 ? .9 : 1.1,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Column(
        spacing: 10,
        children: [
          for (final equation in puzzle.equations)
            Expanded(
              child: _Scale(
                equation: equation,
                solution: run.reviewing ? puzzle.weights : null,
              ),
            ),
        ],
      ),
    ),
  );
  return PlayRound(
    ask: run.reviewing ? review : ask,
    asks: [ask, review],
    said: run.reviewing
        ? saidVerdict(context, run.correct, review.title)
        : null,
    minBoard: pick.least(context),
    hold: 1600,
    board: pick,
  );
}

class _Scale extends StatelessWidget {
  const _Scale({required this.equation, this.solution});

  final BalanceEquation equation;
  final List<int>? solution;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    String side(int sign) => [
      for (final (symbol, coefficient) in equation.coefficients.indexed)
        if (coefficient.sign == sign) _term(coefficient.abs(), symbol),
      if (equation.units.sign == -sign)
        copy.balanceLogicUnits(equation.units.abs()),
    ].join(' + ');
    Widget pan(int sign) => ScaleBlocks(
      letters: [
        for (final (symbol, coefficient) in equation.coefficients.indexed)
          if (coefficient.sign == sign)
            for (var n = 0; n < coefficient.abs(); n++) symbol,
      ],
      weight: equation.units.sign == -sign ? equation.units.abs() : null,
    );
    final weights = solution;
    final weighs = weights == null
        ? null
        : copy.balanceLogicVerified(copy.balanceLogicUnits(_sum(weights)));
    return Semantics(
      container: true,
      label: [copy.balanceLogicEquation(side(1), side(-1)), ?weighs].join(' '),
      excludeSemantics: true,
      child: PlayScale(
        left: pan(1),
        right: pan(-1),
        hub: weights == null ? '=' : '${_sum(weights)} = ${_sum(weights)}',
      ),
    );
  }

  int _sum(List<int> weights) => equation.coefficients.indexed.fold(
    equation.units < 0 ? -equation.units : 0,
    (sum, entry) => sum + (entry.$2 > 0 ? entry.$2 * weights[entry.$1] : 0),
  );
}

String _symbol(int index) => ScaleBlocks.letter(index);

String _term(int count, int index) =>
    count == 1 ? _symbol(index) : '$count × ${_symbol(index)}';
