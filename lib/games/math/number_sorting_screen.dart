import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  NumberSortingRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final touchLayout = switch (Theme.of(context).platform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.fuchsia => true,
    _ => false,
  };
  final separator = copy.localeName.startsWith('vi') ? ',' : '.';
  String display(SortValue value) => value.label(separator);
  final order = run.order;
  void move(int from, int to) {
    final action = NumberSortingRun.moveAction(from, to);
    if (run.canApply(action)) act?.call(action);
  }

  if (run.reviewing) {
    final sorted = run.board.indexed.toList()
      ..sort((first, second) {
        final comparison = first.$2.compareValue(second.$2);
        return comparison == 0 ? first.$1.compareTo(second.$1) : comparison;
      });
    return [
      ChoiceHeading(
        run.correct
            ? copy.numberSortingCorrect
            : copy.numberSortingInversions(run.inversions),
      ),
      const SizedBox(height: 10),
      _OrderReview(
        label: copy.numberSortingPicked,
        values: run.orderedValues.map(display),
      ),
      if (!run.correct) ...[
        const SizedBox(height: 10),
        _OrderReview(
          label: copy.numberSortingSolution,
          values: sorted.map((entry) => display(entry.$2)),
        ),
      ],
      const SizedBox(height: 8),
      Text(copy.numberSortingTies),
    ];
  }
  return [
    ChoiceHeading(copy.numberSortingPrompt),
    const SizedBox(height: 5),
    Text(
      touchLayout
          ? copy.numberSortingTouchControls
          : copy.numberSortingControls,
    ),
    Text(copy.numberSortingTies),
    const SizedBox(height: 8),
    ReorderableListView.builder(
      shrinkWrap: true,
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      itemCount: order.length,
      onReorderItem: move,
      itemBuilder: (context, index) {
        final value = display(run.board[order[index]]);
        final label = copy.numberSortingCard(index + 1, value);
        return Card(
          key: ValueKey((run.round, order[index])),
          margin: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              if (touchLayout)
                ReorderableDelayedDragStartListener(
                  index: index,
                  enabled: act != null,
                  child: _handle,
                )
              else
                ReorderableDragStartListener(
                  index: index,
                  enabled: act != null,
                  child: _handle,
                ),
              Expanded(
                child: Semantics(
                  label: label,
                  child: ExcludeSemantics(
                    child: Text(
                      value,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_up),
                tooltip: copy.numberSortingEarlier(value),
                onPressed: act != null && index > 0
                    ? () => move(index, index - 1)
                    : null,
              ),
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_down),
                tooltip: copy.numberSortingLater(value),
                onPressed: act != null && index + 1 < order.length
                    ? () => move(index, index + 1)
                    : null,
              ),
            ],
          ),
        );
      },
    ),
    const SizedBox(height: 7),
    FilledButton(
      onPressed: act == null ? null : () => act(NumberSortingRun.checkAction),
      child: Text(copy.numberSortingCheck),
    ),
  ];
}

const _handle = ColoredBox(
  color: Colors.transparent,
  child: Padding(
    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    child: ExcludeSemantics(child: Icon(Icons.drag_indicator)),
  ),
);

class _OrderReview extends StatelessWidget {
  const _OrderReview({required this.label, required this.values});

  final String label;
  final Iterable<String> values;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 5),
      Wrap(
        spacing: 5,
        runSpacing: 4,
        children: [for (final value in values) Chip(label: Text(value))],
      ),
    ],
  );
}
