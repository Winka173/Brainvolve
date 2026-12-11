import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_choice_board.dart';
import '../framework/timed_exposure.dart';
import 'color_rush_screen.dart';
import 'flash_compare_rules.dart';
import 'flash_compare_session.dart';

class FlashCompareScreen extends StatefulWidget {
  const FlashCompareScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final FlashCompareStore store;

  @override
  State<FlashCompareScreen> createState() => _FlashCompareScreenState();
}

class _FlashCompareScreenState extends State<FlashCompareScreen> {
  var _mode = TimedChoiceMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      FlashCompareRun,
      FlashCompareSession,
      FlashCompareConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.flashCompareTitle,
      introduction: copy.flashCompareIntro,
      resultTitle: copy.flashCompareResult,
      resultSummary: (copy, run) => copy.colorRushSummary(
        run.correctCount,
        run.questionCount,
        run.wrong,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = FlashCompareTier.values[index];
        return copy.flashCompareScope(
          tier.blocks,
          tier.items,
          tier.differences,
          tier.windowMs / 1000,
        );
      },
      setupExtra: (context, locked) => TimedChoicePace(
        mode: _mode,
        locked: locked,
        onChanged: (mode) => setState(() => _mode = mode),
      ),
      practice: () =>
          FlashCompareRun(FlashCompareDeck.practice(), TimedChoiceMode.untimed),
      buildBoard: (context, run, act) => timedChoiceBoard<FlashPair>(
        context,
        run,
        act,
        (
          stimulus: (BuildContext context, FlashPair pair) {
            final cards = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FlashCardView(pair.left),
                const SizedBox(width: 14),
                FlashCardView(pair.right),
              ],
            );
            final exposure = pair.exposureMs;
            if (!run.timed || exposure == null) return cards;
            final left = exposure - (run.activeMs - run.shownAt);
            return TimedExposure(
              duration: Duration(milliseconds: left.clamp(0, exposure)),
              visible: cards,
              concealed: SizedBox(
                height: 120,
                child: Center(child: Text(copy.flashCompareHidden)),
              ),
              hide: null,
            );
          },
          describe: (BuildContext context, FlashPair pair) =>
              copy.flashCompareItem(
                cardName(copy, pair.left),
                cardName(copy, pair.right),
              ),
          option: (BuildContext context, FlashPair pair, int option) => Text(
            '${option + 1}. ${option == 0 ? copy.flashCompareSame : copy.flashCompareDifferent}',
            textAlign: TextAlign.center,
          ),
          optionLabel: (BuildContext context, FlashPair pair, int option) =>
              copy.colorRushOption(
                option + 1,
                option == 0
                    ? copy.flashCompareSame
                    : copy.flashCompareDifferent,
              ),
        ),
      ),
      advanceLabel: (copy, _) => copy.timedChoiceNext,
      showRoundProgress: false,
      actions: (
        active: store.activeFlashCompare,
        latest: store.latestFlashCompare,
        start: (seed, tier) => store.startFlashCompare(
          seed: seed,
          tier: FlashCompareTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveFlashCompare(session, action, activeMs: elapsed),
        saveTime: store.saveFlashCompareTime,
        discard: store.discardFlashCompare,
      ),
    );
  }
}

String shapeWord(AppLocalizations copy, RushCategory shape) => switch (shape) {
  RushCategory.amberCircle => copy.flashCompareCircle,
  RushCategory.greenTriangle => copy.flashCompareTriangle,
  RushCategory.blueSquare => copy.flashCompareSquare,
  RushCategory.roseDiamond => copy.flashCompareDiamond,
};

String colourWord(AppLocalizations copy, RushCategory colour) =>
    switch (colour) {
      RushCategory.amberCircle => copy.flashCompareAmber,
      RushCategory.greenTriangle => copy.flashCompareGreen,
      RushCategory.blueSquare => copy.flashCompareBlue,
      RushCategory.roseDiamond => copy.flashCompareRose,
    };

String cardName(AppLocalizations copy, FlashCard card) => copy.flashCompareCard(
  card.count,
  colourWord(copy, card.colour),
  shapeWord(copy, card.shape),
);

class FlashCardView extends StatelessWidget {
  const FlashCardView(this.card, {super.key});

  final FlashCard card;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        border: Border.all(color: colors.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SizedBox(
        width: 112,
        height: 120,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var copy = 0; copy < card.count; copy++)
              Padding(
                padding: const EdgeInsets.all(2),
                child: RushToken(
                  card.shape,
                  size: 32,
                  color: rushColors[card.colour],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
