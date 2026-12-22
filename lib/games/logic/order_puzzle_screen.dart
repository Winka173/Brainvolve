import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'order_puzzle_rules.dart';
import 'order_puzzle_session.dart';

class OrderPuzzleScreen extends StatelessWidget {
  const OrderPuzzleScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final OrderPuzzleStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      OrderPuzzleRun,
      OrderPuzzleSession,
      OrderPuzzleConflict
    >(
      initialSeed: initialSeed,
      title: copy.orderPuzzleTitle,
      introduction: copy.orderPuzzleIntro,
      resultTitle: copy.orderPuzzleResult,
      resultSummary: (copy, run) =>
          copy.orderPuzzleGrade(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = OrderPuzzleTier.values[index];
        return copy.orderPuzzleScope(tier.rounds, tier.items);
      },
      practice: () => OrderPuzzleRun(const OrderPuzzleDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeOrderPuzzle,
        latest: store.latestOrderPuzzle,
        start: (seed, tier) => store.startOrderPuzzle(
          seed: seed,
          tier: OrderPuzzleTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveOrderPuzzle(session, action, activeMs: elapsed),
        saveTime: store.saveOrderPuzzleTime,
        discard: store.discardOrderPuzzle,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  OrderPuzzleRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final puzzle = run.puzzle;
  final review = run.reviewing;
  // The clues scroll by themselves where they are longer than this.
  final clues = PlayAsk.tight(context)
      ? 240.0
      : 24.0 +
            puzzle.clues.length *
                (MediaQuery.sizeOf(context).width < 380 ? 44 : 26);
  final ask = PlayAsk(
    copy.orderPuzzleArrange,
    note: copy.orderPuzzleRules,
    brief: PlayAsk.tight(context),
  );
  final wrong = PlayAsk(
    copy.orderPuzzleGrade(run.roundHits, puzzle.clues.length),
    note: copy.orderPuzzleExample(
      puzzle.example.map((item) => _item(copy, item)).join(' / '),
    ),
    brief: ask.brief,
  );
  return PlayRound(
    ask: review && !run.correct ? wrong : ask,
    asks: [ask, if (review) wrong],
    said: !review
        ? null
        : run.correct
        ? copy.orderPuzzleAccepted
        : '${wrong.title}. ${copy.orderPuzzleReview}',
    minBoard: PlayOrder.least(run.order.length) + clues + 12,
    action: FilledButton(
      onPressed: act != null && run.canApply(OrderPuzzleRun.gradeAction)
          ? () => act(OrderPuzzleRun.gradeAction)
          : null,
      child: Text(copy.orderPuzzleCheck, textAlign: TextAlign.center),
    ),
    board: BufferedRoundInput(
      key: ValueKey(run.round),
      run: run,
      send: act,
      builder: (context, queue) => Column(
        spacing: 12,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: PlayFrame.sideways(context) ? 96 : clues,
            ),
            child: SingleChildScrollView(
              child: PlayLines(
                [for (final clue in puzzle.clues) _clue(copy, clue)],
                labels: review
                    ? [
                        for (final clue in puzzle.clues)
                          puzzle.satisfies(run.order, clue)
                              ? copy.orderPuzzleSatisfied(_clue(copy, clue))
                              : copy.orderPuzzleViolated(_clue(copy, clue)),
                      ]
                    : null,
                marks: review
                    ? [
                        for (final clue in puzzle.clues)
                          puzzle.satisfies(run.order, clue),
                      ]
                    : null,
              ),
            ),
          ),
          Expanded(
            child: PlayOrder(
              face: PlayTheme.of(context).face(run.round),
              verdicts: run.correct
                  ? List.filled(run.order.length, true)
                  : null,
              onMove: review
                  ? null
                  : (from, to) {
                      // A drag is the same as pressing an arrow repeatedly.
                      for (var i = from; i != to; i += from < to ? 1 : -1) {
                        queue(OrderPuzzleRun.move(i, up: from > to));
                      }
                    },
              items: [
                for (final (i, item) in run.order.indexed)
                  (
                    key: item,
                    text: _item(copy, item),
                    icon: _icon(item),
                    label: copy.orderPuzzleAt(i + 1, _item(copy, item)),
                    earlier: copy.orderPuzzleUp(_item(copy, item)),
                    later: copy.orderPuzzleDown(_item(copy, item)),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

String _clue(AppLocalizations copy, OrderClue clue) =>
    copy.orderPuzzleBefore(_item(copy, clue.before), _item(copy, clue.after));

String _item(AppLocalizations copy, int item) => switch (item) {
  0 => copy.orderPuzzleMeteorite,
  1 => copy.orderPuzzleFossil,
  2 => copy.orderPuzzleShell,
  3 => copy.orderPuzzleAmber,
  4 => copy.orderPuzzleCompass,
  _ => copy.orderPuzzleLens,
};

IconData _icon(int item) => switch (item) {
  0 => Icons.blur_on_rounded,
  1 => Icons.fingerprint,
  2 => Icons.waves_rounded,
  3 => Icons.hexagon_outlined,
  4 => Icons.explore_outlined,
  _ => Icons.search_rounded,
};
