import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../speed/color_rush_screen.dart';
import 'link_board.dart';
import 'machine_round.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  FlowNetworkRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final n = puzzle.size;
  final pairs = puzzle.ends.length;
  final joined = [
    for (var i = 0; i < pairs; i++) run.joined(i),
  ].where((j) => j).length;
  final selected = run.selected;
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.flowNetworkPrompt,
    solved: copy.flowNetworkCorrect,
    failed: copy.flowNetworkIncorrect,
    note: copy.flowNetworkProgress(joined, pairs),
    help: selected == null
        ? copy.flowNetworkHelp
        : copy.flowNetworkSelected(categoryName(copy, pairColours[selected])),
    exhausted: run.exhausted,
    check: (copy.flowNetworkCheck, FlowNetworkRun.checkAction),
    quiet: [(copy.flowNetworkClear, FlowNetworkRun.resetAction)],
    minBoard: n * 46 + 60,
    board: (send, press) => LinkBoard(
      size: n,
      ends: {
        for (var i = 0; i < n * n; i++)
          if (puzzle.pairAt(i) case final pair?)
            i: FittedBox(child: RushToken(pairColours[pair], size: 40)),
      },
      paths: [
        for (final (pair, cells) in run.paths.indexed)
          (color: rushColors[pairColours[pair]]!, cells: cells),
      ],
      active: {
        for (var i = 0; i < n * n; i++)
          if (selected != null && puzzle.pairAt(i) == selected) i,
      },
      verdict: run.reviewing
          ? (i) => switch (puzzle.pairAt(i)) {
              null => null,
              final pair => run.joined(pair),
            }
          : null,
      boardLabel: copy.gridBoard(n, n),
      label: (i) =>
          copy.mosaicMatchCell(i ~/ n + 1, i % n + 1, cellState(copy, run, i)),
      onCell: run.reviewing ? null : (i) => send(FlowNetworkRun.cellAction(i)),
    ),
  );
}
