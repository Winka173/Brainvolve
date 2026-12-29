import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'number_sorting_rules.dart';
import 'number_sorting_session.dart';

class NumberSortingScreen extends StatelessWidget {
  const NumberSortingScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NumberSortingStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      NumberSortingRun,
      NumberSortingSession,
      NumberSortingConflict
    >(
      initialSeed: initialSeed,
      title: copy.numberSortingTitle,
      introduction: copy.numberSortingIntro,
      resultTitle: copy.numberSortingResult,
      resultSummary: (copy, run) =>
          copy.numberSortingSummary(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = NumberSortingTier.values[index];
        return copy.numberSortingScope(tier.rounds, tier.cards);
      },
      practice: () => NumberSortingRun(const NumberSortingDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeNumberSorting,
        latest: store.latestNumberSorting,
        start: (seed, tier) => store.startNumberSorting(
          seed: seed,
          tier: NumberSortingTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveNumberSorting(session, action, activeMs: elapsed),
        saveTime: store.saveNumberSortingTime,
        discard: store.discardNumberSorting,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  NumberSortingRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final touch = switch (Theme.of(context).platform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.fuchsia => true,
    _ => false,
  };
  final separator = copy.localeName.startsWith('vi') ? ',' : '.';
  final order = run.order;
  final review = run.reviewing;
  final sorted = [...run.board]..sort((a, b) => a.compareValue(b));
  final ask = PlayAsk(
    copy.numberSortingPrompt,
    note: copy.numberSortingTies,
    line: touch ? copy.numberSortingTouchControls : copy.numberSortingControls,
    brief: PlayAsk.tight(context),
  );
  final wrong = PlayAsk(
    copy.numberSortingInversions(run.inversions),
    note:
        '${copy.numberSortingSolution}: '
        '${sorted.map((value) => value.label(separator)).join(' · ')}',
    brief: ask.brief,
  );
  return PlayRound(
    ask: review && !run.correct ? wrong : ask,
    asks: [ask, if (review) wrong],
    said: !review
        ? null
        : run.correct
        ? copy.numberSortingCorrect
        : wrong.title,
    minBoard: PlayOrder.least(order.length),
    action: FilledButton(
      onPressed: act != null && run.canApply(NumberSortingRun.checkAction)
          ? () => act(NumberSortingRun.checkAction)
          : null,
      child: Text(copy.numberSortingCheck, textAlign: TextAlign.center),
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => PlayOrder(
        face: PlayTheme.of(context).face(run.round),
        direction: TextDirection.ltr,
        verdicts: review
            ? [
                for (final (i, card) in order.indexed)
                  run.board[card].compareValue(sorted[i]) == 0,
              ]
            : null,
        onMove: review
            ? null
            : (from, to) => queue(NumberSortingRun.moveAction(from, to)),
        items: [
          for (final (i, card) in order.indexed)
            _item(copy, run, i, card, run.board[card].label(separator)),
        ],
      ),
    ),
  );
}

OrderItem _item(
  AppLocalizations copy,
  NumberSortingRun run,
  int place,
  int card,
  String value,
) => (
  key: (run.round, card),
  text: value,
  icon: null,
  label: copy.numberSortingCard(place + 1, value),
  earlier: copy.numberSortingEarlier(value),
  later: copy.numberSortingLater(value),
);
