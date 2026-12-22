import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../speed/flash_compare_screen.dart';
import 'pattern_sorting_rules.dart';
import 'pattern_sorting_session.dart';

class PatternSortingScreen extends StatelessWidget {
  const PatternSortingScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final PatternSortingStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      PatternSortingRun,
      PatternSortingSession,
      PatternSortingConflict
    >(
      initialSeed: initialSeed,
      title: copy.patternSortingTitle,
      introduction: copy.patternSortingIntro,
      resultTitle: copy.patternSortingResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = PatternSortingTier.values[index];
        return copy.patternSortingScope(tier.rounds, tier.cards, tier.groups);
      },
      practice: () => PatternSortingRun(PatternSortingDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activePatternSorting,
        latest: store.latestPatternSorting,
        start: (seed, tier) => store.startPatternSorting(
          seed: seed,
          tier: PatternSortingTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.savePatternSorting(session, action, activeMs: elapsed),
        saveTime: store.savePatternSortingTime,
        discard: store.discardPatternSorting,
      ),
    );
  }
}

String groupName(AppLocalizations copy, int label) =>
    label == 0 ? copy.patternSortingUnsorted : copy.patternSortingGroup(label);

PlayRound _play(
  BuildContext context,
  PatternSortingRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final puzzle = run.puzzle;
  final review = run.reviewing;
  final brief = PlayAsk.tight(context);
  final n = puzzle.cards.length;
  final wide =
      PlayFrame.sideways(context) || MediaQuery.sizeOf(context).width >= 600;
  final columns = wide ? (n == 9 ? 5 : n ~/ (n == 12 ? 3 : 2)) : 3;
  final reason = copy.patternSortingReview(switch (puzzle.attribute) {
    FlashAttribute.shape => copy.patternSortingBySymbol,
    FlashAttribute.colour => copy.patternSortingByColour,
    FlashAttribute.count => copy.patternSortingByCount,
  });
  final ask = PlayAsk(
    copy.patternSortingPrompt(puzzle.groups),
    note: run.exhausted
        ? copy.spatialGridLimit
        : copy.patternSortingHelp(puzzle.groups),
    brief: brief,
  );
  final wrong = PlayAsk(
    copy.patternSortingIncorrect,
    note: reason,
    brief: brief,
  );
  return PlayRound(
    ask: review && !run.correct ? wrong : ask,
    asks: [ask, wrong],
    said: !review
        ? null
        : run.correct
        ? copy.patternSortingCorrect
        : '${wrong.title}. $reason',
    minBoard: (n / columns).ceil() * 86.0 + 24,
    action: FilledButton(
      onPressed: act != null && run.canApply(PatternSortingRun.checkAction)
          ? () => act(PatternSortingRun.checkAction)
          : null,
      child: Text(copy.patternSortingCheck, textAlign: TextAlign.center),
    ),
    extras: Center(
      child: TextButton(
        onPressed: act != null && run.canApply(PatternSortingRun.clearAction)
            ? () => act(PatternSortingRun.clearAction)
            : null,
        child: Text(copy.patternSortingClear, textAlign: TextAlign.center),
      ),
    ),
    board: BufferedRoundInput(
      key: ValueKey(run.round),
      run: run,
      send: act,
      builder: (context, queue) => PlayGrid(
        count: n,
        columns: columns,
        builder: (context, i) {
          final group = run.labels[i];
          return PlayPiece(
            order: i,
            face: PlayTone.plain,
            look: !review
                ? PieceLook.idle
                : run.correct
                ? PieceLook.right
                : PieceLook.rest,
            label: copy.patternSortingCard(
              i + 1,
              cardName(copy, puzzle.cards[i]),
              groupName(copy, group),
            ),
            onTap: review ? null : () => queue(PatternSortingRun.moveAction(i)),
            content: (look, ink) => Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 7, 4, 2),
                    // On green the drawing keeps a plain ground of its own.
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: look == PieceLook.right ? PlayTone.plain : null,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: FlashCardView(puzzle.cards[i]),
                      ),
                    ),
                  ),
                ),
                _GroupTag(group),
              ],
            ),
          );
        },
      ),
    ),
  );
}

/// Which group a card is in: a number on a colour of its own.
class _GroupTag extends StatelessWidget {
  const _GroupTag(this.group);

  final int group;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: group == 0 ? PlayCell.fixed : PlayTone.letter(group - 1),
        borderRadius: BorderRadius.circular(9),
      ),
      child: SizedBox(
        height: 25,
        width: double.infinity,
        child: PieceText(
          group == 0 ? '–' : '$group',
          color: PlayTone.onFace,
          size: 20,
          pad: EdgeInsets.zero,
        ),
      ),
    ),
  );
}
