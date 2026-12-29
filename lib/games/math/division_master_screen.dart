import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'division_master_rules.dart';
import 'division_master_session.dart';

class DivisionMasterScreen extends StatelessWidget {
  const DivisionMasterScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DivisionMasterStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      DivisionMasterRun,
      DivisionMasterSession,
      DivisionMasterConflict
    >(
      initialSeed: initialSeed,
      title: copy.divisionMasterTitle,
      introduction: copy.divisionMasterIntro,
      resultTitle: copy.divisionMasterResult,
      resultSummary: (copy, run) => [
        copy.divisionMasterSummary(
          run.wins,
          run.roundCount,
          run.quotientsRight,
          run.skippedCount,
        ),
        if (run.totalRemainders > 0)
          copy.divisionMasterRemainderScore(
            run.remaindersRight,
            run.totalRemainders,
          ),
      ].join(' '),
      tierDescription: (index) {
        final tier = DivisionMasterTier.values[index];
        return tier.requestsRemainders
            ? copy.divisionMasterScopeMixed(tier.rounds, tier.maximumDivisor)
            : copy.divisionMasterScopeExact(tier.rounds, tier.maximumDivisor);
      },
      practice: () => DivisionMasterRun(const DivisionMasterDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeDivisionMaster,
        latest: store.latestDivisionMaster,
        start: (seed, tier) => store.startDivisionMaster(
          seed: seed,
          tier: DivisionMasterTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveDivisionMaster(session, action, activeMs: elapsed),
        saveTime: store.saveDivisionMasterTime,
        discard: store.discardDivisionMaster,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  DivisionMasterRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final cue = run.question;
  final review = run.reviewing;
  final both = cue.requestsRemainder;
  final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
  final expansion = both
      ? '${cue.dividend} = ${cue.divisor} × ${cue.quotient} + ${cue.remainder}'
      : '${cue.dividend} = ${cue.divisor} × ${cue.quotient}';
  TypeSlot slot(DivisionField field, String name, String text, int answer) {
    final here = run.field == field;
    return TypeSlot(
      name: both ? name : null,
      text: review && text.isEmpty ? '—' : text,
      label: copy.divisionMasterField(
        name,
        text.isEmpty ? copy.divisionMasterEmpty : text,
      ),
      active: here && !review,
      right: review ? int.tryParse(text) == answer : null,
      answer: '$answer',
      onTap: !both || act == null || review
          ? null
          : () =>
                run.canApply(
                  field == DivisionField.quotient
                      ? DivisionMasterRun.quotientAction
                      : DivisionMasterRun.remainderAction,
                )
                ? act(
                    field == DivisionField.quotient
                        ? DivisionMasterRun.quotientAction
                        : DivisionMasterRun.remainderAction,
                  )
                : null,
    );
  }

  return PlayRound(
    ask: PlayAsk(
      both ? copy.divisionMasterPromptMixed : copy.divisionMasterPromptExact,
      note: both ? copy.divisionMasterPolicy(cue.divisor) : null,
      brief: large,
    ),
    said: !review
        ? null
        : run.skipped
        ? copy.divisionMasterReviewSkip
        : both
        ? copy.divisionMasterPair(cue.quotient, cue.remainder)
        : copy.divisionMasterExpectedQuotient(cue.quotient),
    minBoard: NumberStage.least(names: both),
    action: FilledButton(
      onPressed: act != null && run.canApply(DivisionMasterRun.checkAction)
          ? () => act(DivisionMasterRun.checkAction)
          : null,
      child: Text(copy.divisionMasterCheck, textAlign: TextAlign.center),
    ),
    extras: Center(
      child: TextButton(
        onPressed: act != null && run.canApply(DivisionMasterRun.skipAction)
            ? () => act(DivisionMasterRun.skipAction)
            : null,
        child: Text(copy.divisionMasterSkip),
      ),
    ),
    board: NumberStage(
      run: run,
      send: act,
      can: run.canApply,
      face: PlayTheme.of(context).face(run.round),
      cue: CueFormula(
        '${cue.dividend} ÷ ${cue.divisor}',
        label: copy.divisionMasterEquation(cue.dividend, cue.divisor),
      ),
      slots: [
        slot(
          DivisionField.quotient,
          copy.divisionMasterQuotient,
          run.quotientDraft,
          cue.quotient,
        ),
        if (both)
          slot(
            DivisionField.remainder,
            copy.divisionMasterRemainder,
            run.remainderDraft,
            cue.remainder,
          ),
      ],
      erase: DivisionMasterRun.eraseAction,
      eraseLabel: copy.divisionMasterDelete,
      check: DivisionMasterRun.checkAction,
      keys: {
        LogicalKeyboardKey.keyQ: DivisionMasterRun.quotientAction,
        if (both) LogicalKeyboardKey.keyR: DivisionMasterRun.remainderAction,
      },
      review: review && !run.correct
          ? SingleChildScrollView(
              child: PlayLines([
                expansion,
                both
                    ? copy.divisionMasterPair(cue.quotient, cue.remainder)
                    : copy.divisionMasterExpectedQuotient(cue.quotient),
                if (run.skipped)
                  copy.divisionMasterReviewSkip
                else if (both)
                  copy.divisionMasterWrongBoth(run.quotient!, run.remainder!)
                else
                  copy.divisionMasterWrongQuotient(run.quotient!),
                if (both && !run.skipped && run.remainder! >= cue.divisor)
                  copy.divisionMasterPolicy(cue.divisor),
              ]),
            )
          : null,
    ),
  );
}
