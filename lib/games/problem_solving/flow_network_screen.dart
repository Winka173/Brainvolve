import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../speed/color_rush_screen.dart';
import 'flow_network_rules.dart';
import 'flow_network_session.dart';

class FlowNetworkScreen extends StatelessWidget {
  const FlowNetworkScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final FlowNetworkStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      FlowNetworkRun,
      FlowNetworkSession,
      FlowNetworkConflict
    >(
      initialSeed: initialSeed,
      title: copy.flowNetworkTitle,
      introduction: copy.flowNetworkIntro,
      resultTitle: copy.flowNetworkResult,
      resultSummary: (copy, run) =>
          copy.pipeConnectSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = FlowNetworkTier.values[index];
        return copy.flowNetworkScope(tier.rounds, tier.size, tier.pairs);
      },
      practice: () => FlowNetworkRun(FlowNetworkDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _FlowBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeFlowNetwork,
        latest: store.latestFlowNetwork,
        start: (seed, tier) => store.startFlowNetwork(
          seed: seed,
          tier: FlowNetworkTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveFlowNetwork(session, action, activeMs: elapsed),
        saveTime: store.saveFlowNetworkTime,
        discard: store.discardFlowNetwork,
      ),
    );
  }
}

/// What a cell holds, for screen readers.
String cellState(AppLocalizations copy, FlowNetworkRun run, int cell) {
  final end = run.puzzle.pairAt(cell);
  if (end != null) {
    return copy.flowNetworkEnd(categoryName(copy, pairColours[end]));
  }
  final path = run.pathAt(cell);
  return path == null
      ? copy.gridTransformationEmpty
      : copy.flowNetworkPath(categoryName(copy, pairColours[path]));
}

class _FlowBoard extends StatelessWidget {
  const _FlowBoard(this.run, this.submit);

  final FlowNetworkRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final n = run.puzzle.size;
    final joined = [
      for (var i = 0; i < run.puzzle.ends.length; i++) run.joined(i),
    ].where((j) => j).length;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    final selected = run.selected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.flowNetworkPrompt
              : run.correct
              ? copy.flowNetworkCorrect
              : copy.flowNetworkIncorrect,
        ),
        const SizedBox(height: 4),
        Text(
          selected == null
              ? copy.flowNetworkProgress(joined, run.puzzle.ends.length)
              : '${copy.flowNetworkProgress(joined, run.puzzle.ends.length)} · '
                    '${copy.flowNetworkSelected(categoryName(copy, pairColours[selected]))}',
        ),
        const SizedBox(height: 8),
        Center(
          child: Column(
            children: [
              for (var r = 0; r < n; r++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var c = 0; c < n; c++)
                      _FlowCell(
                        run: run,
                        cell: r * n + c,
                        label: copy.mosaicMatchCell(
                          r + 1,
                          c + 1,
                          cellState(copy, run, r * n + c),
                        ),
                        onPressed: run.reviewing
                            ? null
                            : perform(FlowNetworkRun.cellAction(r * n + c)),
                        colors: colors,
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (!run.reviewing) ...[
          Text(copy.flowNetworkHelp),
          if (run.exhausted) Text(copy.spatialGridLimit),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: perform(FlowNetworkRun.resetAction),
              child: Text(copy.flowNetworkClear),
            ),
          ),
          FilledButton(
            onPressed: perform(FlowNetworkRun.checkAction),
            child: Text(copy.flowNetworkCheck),
          ),
        ],
      ],
    );
  }
}

class _FlowCell extends StatelessWidget {
  const _FlowCell({
    required this.run,
    required this.cell,
    required this.label,
    required this.onPressed,
    required this.colors,
  });

  final FlowNetworkRun run;
  final int cell;
  final String label;
  final VoidCallback? onPressed;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    final end = run.puzzle.pairAt(cell);
    final path = run.pathAt(cell);
    final pair = end ?? path;
    final tint = pair == null ? null : rushColors[pairColours[pair]];
    return Padding(
      padding: const EdgeInsets.all(1),
      child: SizedBox.square(
        dimension: 44,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            backgroundColor: path != null && end == null
                ? tint!.withValues(alpha: .35)
                : null,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
            side: BorderSide(
              color: run.selected != null && run.selected == pair
                  ? colors.primary
                  : colors.outlineVariant,
              width: run.selected != null && run.selected == pair ? 2 : 1,
            ),
          ),
          onPressed: onPressed,
          child: Semantics(
            excludeSemantics: true,
            label: label,
            child: end != null
                ? RushToken(pairColours[end], size: 28)
                : path != null
                ? RushToken(pairColours[path], size: 12)
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
