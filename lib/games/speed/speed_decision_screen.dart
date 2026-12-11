import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_choice_board.dart';
import 'speed_decision_rules.dart';
import 'speed_decision_session.dart';

class SpeedDecisionScreen extends StatefulWidget {
  const SpeedDecisionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SpeedDecisionStore store;

  @override
  State<SpeedDecisionScreen> createState() => _SpeedDecisionScreenState();
}

class _SpeedDecisionScreenState extends State<SpeedDecisionScreen> {
  var _mode = TimedChoiceMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      SpeedDecisionRun,
      SpeedDecisionSession,
      SpeedDecisionConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.speedDecisionTitle,
      introduction: copy.speedDecisionIntro,
      resultTitle: copy.speedDecisionResult,
      resultSummary: (copy, run) => copy.colorRushSummary(
        run.correctCount,
        run.questionCount,
        run.wrong,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = SpeedDecisionTier.values[index];
        return copy.speedDecisionScope(
          tier.blocks,
          tier.items,
          tier.depth,
          tier.windowMs / 1000,
        );
      },
      setupExtra: (context, locked) => TimedChoicePace(
        mode: _mode,
        locked: locked,
        onChanged: (mode) => setState(() => _mode = mode),
      ),
      practice: () => SpeedDecisionRun(
        SpeedDecisionDeck.practice(),
        TimedChoiceMode.untimed,
      ),
      buildBoard: (context, run, act) => timedChoiceBoard<DecisionItem>(
        context,
        run,
        act,
        (
          stimulus: (BuildContext context, DecisionItem item) => Text(
            '${item.value}',
            style: Theme.of(context).textTheme.displayMedium,
          ),
          describe: (BuildContext context, DecisionItem item) =>
              copy.speedDecisionItem(item.value, ruleText(copy, item.rule)),
          option: (BuildContext context, DecisionItem item, int option) => Text(
            '${option + 1}. ${option == 0 ? copy.speedDecisionYes : copy.speedDecisionNo}',
            textAlign: TextAlign.center,
          ),
          optionLabel: (BuildContext context, DecisionItem item, int option) =>
              copy.colorRushOption(
                option + 1,
                option == 0 ? copy.speedDecisionYes : copy.speedDecisionNo,
              ),
        ),
        subtitle: run.reviewing ? null : ruleText(copy, run.problem.rule),
      ),
      advanceLabel: (copy, _) => copy.timedChoiceNext,
      showRoundProgress: false,
      actions: (
        active: store.activeSpeedDecision,
        latest: store.latestSpeedDecision,
        start: (seed, tier) => store.startSpeedDecision(
          seed: seed,
          tier: SpeedDecisionTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveSpeedDecision(session, action, activeMs: elapsed),
        saveTime: store.saveSpeedDecisionTime,
        discard: store.discardSpeedDecision,
      ),
    );
  }
}

String testText(AppLocalizations copy, NumberTest test) => switch (test.kind) {
  TestKind.even => copy.speedDecisionEven,
  TestKind.odd => copy.speedDecisionOdd,
  TestKind.above => copy.speedDecisionAbove(test.value),
  TestKind.below => copy.speedDecisionBelow(test.value),
  TestKind.multiple => copy.speedDecisionMultiple(test.value),
};

/// The block's question, phrased so the grouping of tests is unambiguous.
String ruleText(AppLocalizations copy, DecisionRule rule) {
  final t = [for (final test in rule.tests) testText(copy, test)];
  final condition = switch (rule.shape) {
    RuleShape.single => t[0],
    RuleShape.both => copy.speedDecisionBoth(t[0], t[1]),
    RuleShape.either => copy.speedDecisionEither(t[0], t[1]),
    RuleShape.eitherAnd => copy.speedDecisionAndAlso(
      copy.speedDecisionEither(t[0], t[1]),
      t[2],
    ),
    RuleShape.bothOr => copy.speedDecisionOrElse(
      copy.speedDecisionBoth(t[0], t[1]),
      t[2],
    ),
  };
  return copy.speedDecisionQuestion(condition);
}
