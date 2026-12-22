import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../memory/memory_matrix_grid.dart';
import '../memory/trait_emblem.dart';
import '../memory/memory_matrix_rules.dart';
import 'focus_shift_rules.dart';
import 'focus_shift_session.dart';

class FocusShiftScreen extends StatelessWidget {
  const FocusShiftScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final FocusShiftStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      FocusShiftRun,
      FocusShiftSession,
      FocusShiftConflict
    >(
      initialSeed: initialSeed,
      title: copy.focusShiftTitle,
      introduction: copy.focusShiftIntro,
      resultTitle: copy.focusShiftResult,
      resultSummary: (copy, run) => copy.focusShiftBreakdown(
        run.switchedCorrect,
        run.switchedTotal,
        run.steadyCorrect,
        run.steadyTotal,
      ),
      tierDescription: (index) {
        final tier = FocusShiftTier.values[index];
        return copy.focusShiftScope(tier.rounds, tier.rules, tier.switches);
      },
      practice: () => FocusShiftRun(FocusShiftDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeFocusShift,
        latest: store.latestFocusShift,
        start: (seed, tier) => store.startFocusShift(
          seed: seed,
          tier: FocusShiftTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveFocusShift(session, action, activeMs: elapsed),
        saveTime: store.saveFocusShiftTime,
        discard: store.discardFocusShift,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  FocusShiftRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final trial = run.puzzle;
  final rule = trial.current;
  final previous = trial.old;
  final ask = PlayAsk(
    copy.focusShiftMatch(_rule(copy, rule.rule), _value(copy, rule)),
    note: trial.switched ? copy.focusShiftChanged : null,
  );
  final old =
      run.reviewing &&
      !run.correct &&
      previous != null &&
      trial.switched &&
      FocusShiftTrial.matches(trial.cards[run.selected!], previous);
  final title = copy.focusShiftAnswer(trial.answerIndex + 1);
  final why = previous == null
      ? null
      : copy.focusShiftOldMatch(
          _rule(copy, previous.rule),
          _value(copy, previous),
        );
  // The criterion stays in view once judged; the ring shows which card it is.
  final review = PlayAsk(ask.title, note: old ? why : null);
  return PlayRound(
    ask: run.reviewing ? review : ask,
    asks: [
      ask,
      PlayAsk(ask.title, note: trial.switched ? why : ask.note),
    ],
    said: run.reviewing
        ? saidVerdict(context, run.correct, old ? '$title. $why' : title)
        : null,
    minBoard: PlayGrid.least(trial.cards.length),
    board: PlayPick(
      run: run,
      count: trial.cards.length,
      answer: trial.answerIndex,
      selected: run.selected,
      send: act,
      action: (index) => index.toRadixString(20),
      pad: .02,
      minAspect: .55,
      maxAspect: 1,
      label: (index) {
        final card = trial.cards[index];
        final status = !run.reviewing
            ? null
            : index == trial.answerIndex
            ? (index == run.selected
                  ? copy.focusShiftCorrectPicked
                  : copy.focusShiftCorrect)
            : index == run.selected
            ? copy.focusShiftIncorrect
            : null;
        return [
          copy.focusShiftCard(index + 1),
          copy.focusShiftAttributes(
            matrixShapeName(copy, card.shape),
            matrixTextureName(copy, card.texture),
            card.quantity,
            _frame(copy, card.frame),
          ),
          ?status,
        ].join(' · ');
      },
      content: (index, ink) {
        final card = trial.cards[index];
        return TraitEmblem(
          shape: card.shape,
          texture: card.texture,
          quantity: card.quantity,
          frames: card.frame,
          ink: ink,
        );
      },
    ),
  );
}

String _rule(AppLocalizations copy, FocusShiftRule rule) => switch (rule) {
  FocusShiftRule.shape => copy.shapeDeductionShape,
  FocusShiftRule.texture => copy.shapeDeductionTexture,
  FocusShiftRule.quantity => copy.shapeDeductionQuantity,
  FocusShiftRule.frame => copy.ruleDiscoveryFrame,
};

String _value(AppLocalizations copy, FocusCriterion criterion) =>
    switch (criterion.rule) {
      FocusShiftRule.shape => matrixShapeName(
        copy,
        MatrixShape.values[criterion.value],
      ),
      FocusShiftRule.texture => matrixTextureName(
        copy,
        MatrixTexture.values[criterion.value],
      ),
      FocusShiftRule.quantity => '${criterion.value}',
      FocusShiftRule.frame => _frame(copy, criterion.value),
    };

String _frame(AppLocalizations copy, int layers) =>
    layers == 1 ? copy.ruleDiscoverySingle : copy.ruleDiscoveryDouble;
