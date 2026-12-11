import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _ChainBoard(run, submit),
        ),
      ],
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
  Icons.arrow_upward,
  Icons.arrow_forward,
  Icons.arrow_downward,
  Icons.arrow_back,
];

class _ChainBoard extends StatelessWidget {
  const _ChainBoard(this.run, this.submit);

  final ChainReactionRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final board = run.board;
    final n = board.size;
    final chain = run.chain;
    final names = directionNames(copy);
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.chainReactionPrompt
              : run.correct
              ? copy.chainReactionCorrect
              : copy.chainReactionIncorrect(chain.length, board.cells.length),
        ),
        const SizedBox(height: 4),
        Semantics(
          liveRegion: true,
          child: Text(
            copy.chainReactionPreview(
              chain.map(elementName).join(' - '),
              chain.length,
              board.cells.length,
            ),
          ),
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
                      () {
                        final i = board.cells.indexOf((r, c));
                        return Padding(
                          padding: const EdgeInsets.all(1),
                          child: SizedBox.square(
                            dimension: 46,
                            child: i < 0
                                ? DecoratedBox(
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: colors.outlineVariant,
                                      ),
                                    ),
                                  )
                                : OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      backgroundColor: chain.contains(i)
                                          ? colors.primaryContainer
                                          : null,
                                      side: BorderSide(
                                        color: board.turnable[i]
                                            ? colors.tertiary
                                            : colors.outline,
                                        width: board.turnable[i] ? 3 : 1,
                                      ),
                                    ),
                                    onPressed: run.reviewing
                                        ? null
                                        : perform(
                                            ChainReactionRun.turnAction(i),
                                          ),
                                    child: Semantics(
                                      excludeSemantics: true,
                                      label: copy.chainReactionElement(
                                        elementName(i),
                                        r + 1,
                                        c + 1,
                                        names[run.arrows[i]],
                                        i == 0
                                            ? copy.chainReactionSpark
                                            : board.turnable[i]
                                            ? copy.chainReactionTurnable
                                            : copy.chainReactionFixed,
                                      ),
                                      child: FittedBox(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              elementName(i),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                            Icon(
                                              _arrowIcons[run.arrows[i]],
                                              size: 18,
                                              color: i == 0
                                                  ? colors.error
                                                  : colors.onSurface,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                        );
                      }(),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (!run.reviewing) ...[
          Text(copy.chainReactionHelp),
          if (run.exhausted) Text(copy.spatialGridLimit),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: perform(ChainReactionRun.resetAction),
              child: Text(copy.chainReactionReset),
            ),
          ),
          FilledButton(
            onPressed: perform(ChainReactionRun.fireAction),
            child: Text(copy.chainReactionFire),
          ),
        ],
      ],
    );
  }
}
