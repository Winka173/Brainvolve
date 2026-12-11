import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_choice_board.dart';
import 'rapid_sorting_rules.dart';
import 'rapid_sorting_session.dart';

class RapidSortingScreen extends StatefulWidget {
  const RapidSortingScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final RapidSortingStore store;

  @override
  State<RapidSortingScreen> createState() => _RapidSortingScreenState();
}

class _RapidSortingScreenState extends State<RapidSortingScreen> {
  var _mode = TimedChoiceMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      RapidSortingRun,
      RapidSortingSession,
      RapidSortingConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.rapidSortingTitle,
      introduction: copy.rapidSortingIntro,
      resultTitle: copy.rapidSortingResult,
      resultSummary: (copy, run) => copy.colorRushSummary(
        run.correctCount,
        run.questionCount,
        run.wrong,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = RapidSortingTier.values[index];
        return copy.rapidSortingScope(
          tier.blocks,
          tier.items,
          tier.rules.length,
          tier.windowMs / 1000,
        );
      },
      setupExtra: (context, locked) => TimedChoicePace(
        mode: _mode,
        locked: locked,
        onChanged: (mode) => setState(() => _mode = mode),
      ),
      practice: () =>
          RapidSortingRun(RapidSortingDeck.practice(), TimedChoiceMode.untimed),
      buildBoard: (context, run, act) => [
        ...timedChoiceBoard<SortItem>(
          context,
          run,
          act,
          (
            stimulus: (BuildContext context, SortItem item) => Text(
              '${item.value}',
              style: Theme.of(context).textTheme.displayMedium,
            ),
            describe: (BuildContext context, SortItem item) =>
                copy.rapidSortingItem(item.value, ruleName(copy, item.rule)),
            option: (BuildContext context, SortItem item, int option) => Text(
              '${option + 1}. ${binName(copy, item.rule, option)}',
              textAlign: TextAlign.center,
            ),
            optionLabel: (BuildContext context, SortItem item, int option) =>
                copy.colorRushOption(
                  option + 1,
                  binName(copy, item.rule, option),
                ),
          ),
          subtitle: run.reviewing ? null : ruleName(copy, run.problem.rule),
        ),
      ],
      advanceLabel: (copy, _) => copy.timedChoiceNext,
      showRoundProgress: false,
      actions: (
        active: store.activeRapidSorting,
        latest: store.latestRapidSorting,
        start: (seed, tier) => store.startRapidSorting(
          seed: seed,
          tier: RapidSortingTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveRapidSorting(session, action, activeMs: elapsed),
        saveTime: store.saveRapidSortingTime,
        discard: store.discardRapidSorting,
      ),
    );
  }
}

String ruleName(AppLocalizations copy, SortRule rule) => switch (rule) {
  SortRule.parity => copy.rapidSortingParity,
  SortRule.threshold => copy.rapidSortingThreshold(SortRule.cut),
  SortRule.multipleOfThree => copy.rapidSortingMultiple,
  SortRule.bands => copy.rapidSortingBands(SortRule.low, SortRule.high),
  SortRule.evenAndLarge => copy.rapidSortingEvenLarge(SortRule.cut),
};

String binName(AppLocalizations copy, SortRule rule, int bin) => switch ((
  rule,
  bin,
)) {
  (SortRule.parity, 0) => copy.rapidSortingEven,
  (SortRule.parity, _) => copy.rapidSortingOdd,
  (SortRule.threshold, 0) => copy.rapidSortingBelow(SortRule.cut),
  (SortRule.threshold, _) => copy.rapidSortingAtLeast(SortRule.cut),
  (SortRule.multipleOfThree, 0) => copy.rapidSortingMultipleYes,
  (SortRule.multipleOfThree, _) => copy.rapidSortingMultipleNo,
  (SortRule.bands, 0) => copy.rapidSortingBelow(SortRule.low),
  (SortRule.bands, 1) => copy.rapidSortingBetween(SortRule.low, SortRule.high),
  (SortRule.bands, _) => copy.rapidSortingAbove(SortRule.high),
  (SortRule.evenAndLarge, 0) => copy.rapidSortingEvenAbove(SortRule.cut),
  (SortRule.evenAndLarge, _) => copy.rapidSortingOther,
};
