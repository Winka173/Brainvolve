import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_choice_board.dart';
import 'number_rush_rules.dart';
import 'number_rush_session.dart';

class NumberRushScreen extends StatefulWidget {
  const NumberRushScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NumberRushStore store;

  @override
  State<NumberRushScreen> createState() => _NumberRushScreenState();
}

class _NumberRushScreenState extends State<NumberRushScreen> {
  var _mode = TimedChoiceMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      NumberRushRun,
      NumberRushSession,
      NumberRushConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.numberRushTitle,
      introduction: copy.numberRushIntro,
      resultTitle: copy.numberRushResult,
      resultSummary: (copy, run) => copy.colorRushSummary(
        run.correctCount,
        run.questionCount,
        run.wrong,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = NumberRushTier.values[index];
        return copy.numberRushScope(
          tier.blocks,
          tier.items,
          tier.low,
          tier.high,
          tier.windowMs / 1000,
        );
      },
      setupExtra: (context, locked) => TimedChoicePace(
        mode: _mode,
        locked: locked,
        onChanged: (mode) => setState(() => _mode = mode),
      ),
      practice: () =>
          NumberRushRun(NumberRushDeck.practice(), TimedChoiceMode.untimed),
      buildBoard: (context, run, act) =>
          timedChoiceBoard<RushField>(context, run, act, (
            stimulus: (BuildContext context, RushField field) => Text(
              criterionText(copy, field.criterion),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            describe: (BuildContext context, RushField field) =>
                copy.numberRushItem(
                  criterionText(copy, field.criterion),
                  field.numbers.join(', '),
                ),
            option: (BuildContext context, RushField field, int option) => Text(
              '${field.numbers[option]}',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            optionLabel: (BuildContext context, RushField field, int option) =>
                copy.colorRushOption(option + 1, '${field.numbers[option]}'),
          )),
      advanceLabel: (copy, _) => copy.timedChoiceNext,
      showRoundProgress: false,
      actions: (
        active: store.activeNumberRush,
        latest: store.latestNumberRush,
        start: (seed, tier) => store.startNumberRush(
          seed: seed,
          tier: NumberRushTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveNumberRush(session, action, activeMs: elapsed),
        saveTime: store.saveNumberRushTime,
        discard: store.discardNumberRush,
      ),
    );
  }
}

String criterionText(AppLocalizations copy, RushCriterion criterion) =>
    switch (criterion.kind) {
      CriterionKind.even => copy.numberRushEven,
      CriterionKind.multiple => copy.numberRushMultiple(criterion.value),
      CriterionKind.prime => copy.numberRushPrime,
      CriterionKind.square => copy.numberRushSquare,
    };
