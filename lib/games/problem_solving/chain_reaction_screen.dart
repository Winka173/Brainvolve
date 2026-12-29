import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'machine_round.dart';
import 'chain_reaction_rules.dart';
import 'chain_reaction_session.dart';

class ChainReactionScreen extends StatelessWidget {
  const ChainReactionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ChainReactionStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ChainReactionRun,
      ChainReactionSession,
      ChainReactionConflict
    >(
      initialSeed: initialSeed,
      title: copy.chainReactionTitle,
      introduction: copy.chainReactionIntro,
      resultTitle: copy.chainReactionResult,
      resultSummary: (copy, run) =>
          copy.chainReactionSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = ChainReactionTier.values[index];
        return copy.chainReactionScope(
          tier.rounds,
          tier.elements,
          tier.turnable,
        );
      },
      practice: () => ChainReactionRun(ChainReactionDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeChainReaction,
        latest: store.latestChainReaction,
        start: (seed, tier) => store.startChainReaction(
          seed: seed,
          tier: ChainReactionTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveChainReaction(session, action, activeMs: elapsed),
        saveTime: store.saveChainReactionTime,
        discard: store.discardChainReaction,
      ),
    );
  }
}

String elementName(int i) => String.fromCharCode(65 + i);

List<String> directionNames(AppLocalizations copy) => [
  copy.directionRushUp,
  copy.directionRushRight,
  copy.directionRushDown,
  copy.directionRushLeft,
];

const _arrowIcons = [
  Icons.arrow_upward_rounded,
  Icons.arrow_forward_rounded,
  Icons.arrow_downward_rounded,
  Icons.arrow_back_rounded,
];

PlayRound _play(
  BuildContext context,
  ChainReactionRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final board = run.board;
  final n = board.size;
  final chain = run.chain;
  final names = directionNames(copy);
  final elements = {
    for (final (i, (r, c)) in board.cells.indexed) r * n + c: i,
  };
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.chainReactionPrompt,
    solved: copy.chainReactionCorrect,
    failed: copy.chainReactionIncorrect(chain.length, board.cells.length),
    note: copy.chainReactionPreview(
      chain.map(elementName).join(' - '),
      chain.length,
      board.cells.length,
    ),
    help: copy.chainReactionHelp,
    exhausted: run.exhausted,
    check: (copy.chainReactionFire, ChainReactionRun.fireAction),
    quiet: [(copy.chainReactionReset, ChainReactionRun.resetAction)],
    minBoard: PlayCells.least(n) + 44,
    board: (send, press) => PlayCells(
      rows: n,
      columns: n,
      most: 84,
      boardLabel: copy.gridBoard(n, n),
      verdict: run.reviewing
          ? (i) => elements[i] == null ? null : chain.contains(elements[i])
          : null,
      label: (i) {
        final element = elements[i];
        if (element == null) {
          return copy.gridCellLabel(i ~/ n + 1, i % n + 1, copy.gridEmpty);
        }
        return copy.chainReactionElement(
          elementName(element),
          i ~/ n + 1,
          i % n + 1,
          names[run.arrows[element]],
          element == 0
              ? copy.chainReactionSpark
              : board.turnable[element]
              ? copy.chainReactionTurnable
              : copy.chainReactionFixed,
        );
      },
      enabled: (i) => elements[i] != null && board.turnable[elements[i]!],
      onTap: run.reviewing
          ? null
          : (i) => send(ChainReactionRun.turnAction(elements[i]!)),
      cell: (i) {
        final element = elements[i];
        if (element == null) return const PlayCell.bare();
        final on = chain.contains(element);
        Widget art(Color ink) => _Element(
          name: elementName(element),
          arrow: run.arrows[element],
          spark: element == 0,
          ink: ink,
        );
        // Raised arrows can be turned, sunk ones cannot; those the spark
        // reaches are lit.
        return board.turnable[element]
            ? PlayCell(
                face: on ? PlayTone.lit : PlayTone.plain,
                value: run.arrows[element],
                content: art,
              )
            : PlayCell.given(
                face: on ? PlayTone.lit : PlayCell.fixed,
                content: art,
              );
      },
    ),
  );
}

/// A letter over the arrow that says what goes off next; the spark burns.
class _Element extends StatelessWidget {
  const _Element({
    required this.name,
    required this.arrow,
    required this.spark,
    required this.ink,
  });

  final String name;
  final int arrow;
  final bool spark;
  final Color ink;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = box.biggest.shortestSide;
      return Stack(
        children: [
          Positioned(
            left: side * .06,
            top: side * .02,
            child: spark
                ? Icon(
                    Icons.local_fire_department_rounded,
                    color: ink,
                    size: side * .46,
                  )
                : Text(
                    name,
                    textScaler: TextScaler.noScaling,
                    style: playText(
                      context,
                      side * .3,
                      display: true,
                      color: ink,
                      height: 1.1,
                    ),
                  ),
          ),
          Align(
            alignment: const Alignment(.35, .55),
            child: Icon(_arrowIcons[arrow], color: ink, size: side * .66),
          ),
        ],
      );
    },
  );
}
