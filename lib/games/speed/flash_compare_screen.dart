import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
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
      playRound: (context, run, act) => streamRound<FlashPair>(
        context,
        run,
        act,
        StreamArt(
          empty: const _Pair(null),
          cue: (context, pair) {
            final cards = _Pair(pair);
            final exposure = pair.exposureMs;
            if (!run.timed || exposure == null) return cards;
            final left = exposure - (run.activeMs - run.shownAt);
            return TimedExposure(
              key: ValueKey((run.round, run.index)),
              duration: Duration(milliseconds: left.clamp(0, exposure)),
              visible: cards,
              concealed: const _Pair(null),
              hide: null,
            );
          },
          describe: (pair) => copy.flashCompareItem(
            cardName(copy, pair.left),
            cardName(copy, pair.right),
          ),
          option: (pair, i) =>
              (look, ink) => PieceText(
                i == 0 ? copy.flashCompareSame : copy.flashCompareDifferent,
                color: ink,
              ),
          optionLabel: (pair, i) => copy.colorRushOption(
            i + 1,
            i == 0 ? copy.flashCompareSame : copy.flashCompareDifferent,
          ),
        ),
      ),
      itemMarks: (run) => streamMarks(run.responses),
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

/// The two cards; empty places once they are gone.
class _Pair extends StatelessWidget {
  const _Pair(this.pair);

  final FlashPair? pair;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 14,
    children: [
      for (final card in [pair?.left, pair?.right])
        Expanded(
          child: card == null
              ? const CuePiece.empty(aspect: .82)
              : CuePiece(aspect: .82, child: FlashCardView(card)),
        ),
    ],
  );
}

class FlashCardView extends StatelessWidget {
  const FlashCardView(this.card, {super.key});

  final FlashCard card;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var copy = 0; copy < card.count; copy++)
          RushToken(
            card.shape,
            size: math.min(
              // Inside a FittedBox there is no limit to share.
              box.hasBoundedHeight
                  ? box.maxHeight / math.max(card.count, 2)
                  : 32,
              box.maxWidth * .8,
            ),
            color: rushColors[card.colour],
          ),
      ],
    ),
  );
}
