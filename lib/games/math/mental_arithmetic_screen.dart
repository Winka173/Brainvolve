import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'equation_builder_rules.dart' show EquationOperator;
import 'mental_arithmetic_rules.dart';
import 'mental_arithmetic_session.dart';

class MentalArithmeticScreen extends StatelessWidget {
  const MentalArithmeticScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MentalArithmeticStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MentalArithmeticRun,
      MentalArithmeticSession,
      MentalArithmeticConflict
    >(
      initialSeed: initialSeed,
      title: copy.mentalArithmeticTitle,
      introduction: copy.mentalArithmeticIntro,
      resultTitle: copy.mentalArithmeticResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = MentalArithmeticTier.values[index];
        return copy.mentalArithmeticScope(tier.rounds, tier.steps);
      },
      practice: () => MentalArithmeticRun(MentalArithmeticDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeMentalArithmetic,
        latest: store.latestMentalArithmetic,
        start: (seed, tier) => store.startMentalArithmetic(
          seed: seed,
          tier: MentalArithmeticTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMentalArithmetic(session, action, activeMs: elapsed),
        saveTime: store.saveMentalArithmeticTime,
        discard: store.discardMentalArithmetic,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  MentalArithmeticRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final chain = run.chain;
  final phase = run.phase;
  final review = run.reviewing;
  final steps = chain.steps.length;
  final totals = [chain.opening, ...chain.totals];
  final card = switch (phase) {
    MentalArithmeticPhase.ready => (
      copy.mentalArithmeticOpening(_number(chain.opening)),
      _number(chain.opening),
      null,
      copy.mentalArithmeticNext,
    ),
    MentalArithmeticPhase.cue => (
      _step(copy, chain.steps[run.index]),
      '${chain.steps[run.index].operation.symbol} '
          '${chain.steps[run.index].operand}',
      copy.mentalArithmeticProgress(run.index + 1, steps),
      run.index + 1 == steps
          ? copy.mentalArithmeticAnswerNow
          : copy.mentalArithmeticNext,
    ),
    _ => null,
  };
  final asks = [PlayAsk(copy.mentalArithmeticPrompt)];
  if (card case (final title, final figure, final note, final button)) {
    return PlayRound(
      ask: PlayAsk(title, note: note),
      asks: asks,
      minBoard: 200,
      action: FilledButton(
        onPressed: act == null
            ? null
            : () => act(MentalArithmeticRun.nextCueAction),
        child: Text(button, textAlign: TextAlign.center),
      ),
      board: CuePiece(
        key: ValueKey((run.round, phase, run.index)),
        face: PlayTheme.of(context).face(run.round),
        aspect: 1.35,
        most: 260,
        child: CueFormula(figure, label: title, size: 96),
      ),
    );
  }
  final answer = _number(chain.answer);
  return PlayRound(
    ask: asks.single,
    said: review
        ? saidVerdict(context, run.correct, copy.mentalArithmeticAnswer(answer))
        : null,
    minBoard: NumberStage.least(cue: false),
    action: FilledButton(
      onPressed: act != null && run.canApply(MentalArithmeticRun.checkAction)
          ? () => act(MentalArithmeticRun.checkAction)
          : null,
      child: Text(copy.mentalArithmeticCheck, textAlign: TextAlign.center),
    ),
    board: NumberStage(
      run: run,
      send: act,
      can: run.canApply,
      face: PlayTheme.of(context).face(run.round),
      slots: [
        TypeSlot(
          text: run.draft,
          label: run.draft.isEmpty
              ? copy.mentalArithmeticBlank
              : copy.mentalArithmeticDraft(run.draft),
          active: !review,
          right: review ? run.correct : null,
          answer: answer,
        ),
      ],
      erase: MentalArithmeticRun.eraseAction,
      eraseLabel: copy.missingNumberDelete,
      check: MentalArithmeticRun.checkAction,
      extra: run.allowNegative
          ? (
              action: MentalArithmeticRun.negativeAction,
              text: '±',
              label: copy.missingNumberToggleSign,
              keys: {
                LogicalKeyboardKey.minus,
                LogicalKeyboardKey.numpadSubtract,
              },
            )
          : null,
      review: review && !run.correct
          ? SingleChildScrollView(
              child: PlayLines([
                for (final (i, step) in chain.steps.indexed)
                  copy.mentalArithmeticReviewStep(
                    i + 1,
                    _number(totals[i]),
                    step.operation.symbol,
                    step.operand,
                    _number(totals[i + 1]),
                  ),
              ]),
            )
          : null,
    ),
  );
}

String _step(AppLocalizations copy, MentalStep step) =>
    switch (step.operation) {
      EquationOperator.add => copy.mentalArithmeticAdd(step.operand),
      EquationOperator.subtract => copy.mentalArithmeticSubtract(step.operand),
      EquationOperator.multiply => copy.mentalArithmeticMultiply(step.operand),
      EquationOperator.divide => copy.mentalArithmeticDivide(step.operand),
    };

String _number(int value) => value < 0 ? '−${-value}' : '$value';
