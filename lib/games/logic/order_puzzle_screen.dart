import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'order_puzzle_rules.dart';
import 'order_puzzle_session.dart';
import '../../core/design/finite_motion.dart';
import '../../core/audio/haptics.dart';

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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  OrderPuzzleRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  return [
    ChoiceHeading(
      run.reviewing
          ? copy.orderPuzzleGrade(run.roundHits, puzzle.clues.length)
          : copy.orderPuzzleArrange,
    ),
    const SizedBox(height: 8),
    Text(
      run.reviewing
          ? (run.correct ? copy.orderPuzzleAccepted : copy.orderPuzzleReview)
          : copy.orderPuzzleRules,
    ),
    const SizedBox(height: 10),
    for (final clue in puzzle.clues)
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          run.reviewing
              ? (puzzle.satisfies(run.order, clue)
                    ? copy.orderPuzzleSatisfied(_clue(copy, clue))
                    : copy.orderPuzzleViolated(_clue(copy, clue)))
              : _clue(copy, clue),
        ),
      ),
    const SizedBox(height: 10),
    BufferedRoundInput(
      key: ValueKey(run.round),
      run: run,
      send: act,
      builder: (context, submit) => _OrderList(
        order: run.order,
        editable: !run.reviewing,
        act: act == null ? null : submit,
      ),
    ),
    if (run.reviewing && !run.correct) ...[
      const SizedBox(height: 10),
      Text(
        copy.orderPuzzleExample(
          puzzle.example.map((item) => _item(copy, item)).join(' / '),
        ),
      ),
    ],
    if (!run.reviewing) ...[
      const SizedBox(height: 16),
      FilledButton(
        onPressed: act == null ? null : () => act(OrderPuzzleRun.gradeAction),
        child: Text(copy.orderPuzzleCheck),
      ),
    ],
  ];
}

class _OrderList extends StatelessWidget {
  const _OrderList({
    required this.order,
    required this.editable,
    required this.act,
  });

  final List<int> order;
  final bool editable;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, piece) in order.indexed)
          _DragRow(
            key: ValueKey(piece),
            index: index,
            enabled: editable && act != null,
            onDrop: (from) {
              final send = act;
              if (send == null) return;
              // Dragging a row is the same as pressing up or down repeatedly.
              for (var i = from; i != index; i += from < index ? 1 : -1) {
                send(OrderPuzzleRun.move(i, up: from > index));
              }
            },
            child: Card(
              margin: const EdgeInsets.only(bottom: 7),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 6, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          ExcludeSemantics(child: Icon(_icon(piece), size: 23)),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Semantics(
                              container: true,
                              header: true,
                              excludeSemantics: true,
                              label: copy.orderPuzzleAt(
                                index + 1,
                                _item(copy, piece),
                              ),
                              child: Text(
                                _item(copy, piece),
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (editable) ...[
                      _MoveButton(
                        label: copy.orderPuzzleUp(_item(copy, piece)),
                        move: act == null || index == 0
                            ? null
                            : () => act!(OrderPuzzleRun.move(index, up: true)),
                        icon: Icons.keyboard_arrow_up_rounded,
                      ),
                      _MoveButton(
                        label: copy.orderPuzzleDown(_item(copy, piece)),
                        move: act == null || index == order.length - 1
                            ? null
                            : () => act!(OrderPuzzleRun.move(index, up: false)),
                        icon: Icons.keyboard_arrow_down_rounded,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A row that can be dragged onto another row to move it there.
class _DragRow extends StatelessWidget {
  const _DragRow({
    super.key,
    required this.index,
    required this.enabled,
    required this.onDrop,
    required this.child,
  });

  final int index;
  final bool enabled;
  final ValueChanged<int> onDrop;
  final Widget child;

  @override
  Widget build(BuildContext context) => DragTarget<int>(
    onWillAcceptWithDetails: (d) {
      final ok = enabled && d.data != index;
      if (ok) Haptics.selection();
      return ok;
    },
    onAcceptWithDetails: (d) => onDrop(d.data),
    builder: (context, hovering, _) => LongPressDraggable<int>(
      data: index,
      maxSimultaneousDrags: enabled ? 1 : 0,
      feedback: LiftedDrag(child: SizedBox(width: 280, child: child)),
      childWhenDragging: Opacity(opacity: .35, child: child),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: hovering.isEmpty
              ? null
              : Border(
                  top: BorderSide(
                    color: Theme.of(context).colorScheme.primary,
                    width: 3,
                  ),
                ),
        ),
        child: child,
      ),
    ),
  );
}

class _MoveButton extends StatelessWidget {
  const _MoveButton({
    required this.label,
    required this.icon,
    required this.move,
  });

  final String label;
  final IconData icon;
  final VoidCallback? move;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    excludeFromSemantics: true,
    child: IconButton(
      onPressed: move,
      icon: Semantics(label: label, excludeSemantics: true, child: Icon(icon)),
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
