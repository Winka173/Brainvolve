import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'missing_number_rules.dart';
import 'missing_number_session.dart';

class MissingNumberScreen extends StatelessWidget {
  const MissingNumberScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MissingNumberStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MissingNumberRun,
      MissingNumberSession,
      MissingNumberConflict
    >(
      initialSeed: initialSeed,
      title: copy.missingNumberTitle,
      introduction: copy.missingNumberIntro,
      resultTitle: copy.missingNumberResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = MissingNumberTier.values[index];
        return tier.signed
            ? copy.missingNumberScopeSigned(tier.rounds, tier.maximum)
            : copy.missingNumberScope(tier.rounds, tier.maximum);
      },
      practice: () => MissingNumberRun(const MissingNumberDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeMissingNumber,
        latest: store.latestMissingNumber,
        start: (seed, tier) => store.startMissingNumber(
          seed: seed,
          tier: MissingNumberTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMissingNumber(session, action, activeMs: elapsed),
        saveTime: store.saveMissingNumberTime,
        discard: store.discardMissingNumber,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  MissingNumberRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final question = run.question;
  final review = run.reviewing;
  final answer = _number(question.answer);
  final result = _number(question.result);
  return PlayRound(
    ask: PlayAsk(copy.missingNumberPrompt),
    said: review
        ? saidVerdict(context, run.correct, copy.missingNumberSolved(answer))
        : null,
    minBoard: NumberStage.least(),
    action: FilledButton(
      onPressed: act != null && run.canApply(MissingNumberRun.checkAction)
          ? () => act(MissingNumberRun.checkAction)
          : null,
      child: Text(copy.missingNumberCheck, textAlign: TextAlign.center),
    ),
    board: NumberStage(
      run: run,
      send: act,
      can: run.canApply,
      face: PlayTheme.of(context).face(run.round),
      cue: CueFormula(
        review
            ? '${question.solved()} = $result'
            : '${question.expression('?')} = $result',
        label: copy.missingNumberEquation(
          review
              ? question.solved()
              : question.expression(copy.missingNumberBlank),
          result,
        ),
        size: 52,
      ),
      slots: [
        TypeSlot(
          text: run.draft,
          label: run.draft.isEmpty
              ? copy.missingNumberBlankDraft
              : copy.missingNumberDraft(run.draft),
          active: !review,
          right: review ? run.correct : null,
          answer: answer,
        ),
      ],
      erase: MissingNumberRun.eraseAction,
      eraseLabel: copy.missingNumberDelete,
      check: MissingNumberRun.checkAction,
      extra: run.allowNegative
          ? (
              action: MissingNumberRun.negativeAction,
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
                '${question.solved()} = $result',
                copy.missingNumberSolved(answer),
                copy.missingNumberPicked(_number(run.answer!)),
              ]),
            )
          : null,
    ),
  );
}

String _number(int value) => value < 0 ? '−${-value}' : '$value';
