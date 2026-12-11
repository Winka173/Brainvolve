import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'limited_moves_rules.dart';
import 'limited_moves_session.dart';

class LimitedMovesScreen extends StatelessWidget {
  const LimitedMovesScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final LimitedMovesStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      LimitedMovesRun,
      LimitedMovesSession,
      LimitedMovesConflict
    >(
      initialSeed: initialSeed,
      title: copy.limitedMovesTitle,
      introduction: copy.limitedMovesIntro,
      resultTitle: copy.limitedMovesResult,
      resultSummary: (copy, run) =>
          copy.sokobanSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = LimitedMovesTier.values[index];
        return copy.limitedMovesScope(tier.rounds, tier.size, tier.slack);
      },
      practice: () => LimitedMovesRun(LimitedMovesDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _LightsBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeLimitedMoves,
        latest: store.latestLimitedMoves,
        start: (seed, tier) => store.startLimitedMoves(
          seed: seed,
          tier: LimitedMovesTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveLimitedMoves(session, action, activeMs: elapsed),
        saveTime: store.saveLimitedMovesTime,
        discard: store.discardLimitedMoves,
      ),
    );
  }
}

class _LightsBoard extends StatelessWidget {
  const _LightsBoard(this.run, this.submit);

  final LimitedMovesRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final n = run.board.size;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    final on = run.lit.where((l) => l).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.limitedMovesPrompt(run.board.budget)
              : run.correct
              ? copy.sokobanCorrect(run.moves)
              : copy.sokobanIncorrect,
        ),
        const SizedBox(height: 4),
        Semantics(
          liveRegion: true,
          child: Text(copy.limitedMovesStatus(on, run.moves, run.left)),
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
                      Padding(
                        padding: const EdgeInsets.all(2),
                        child: SizedBox.square(
                          dimension: n <= 4 ? 60 : 50,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              padding: EdgeInsets.zero,
                              backgroundColor: run.lit[r * n + c]
                                  ? colors.tertiary
                                  : colors.surfaceContainerHighest,
                              foregroundColor: run.lit[r * n + c]
                                  ? colors.onTertiary
                                  : colors.onSurfaceVariant,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: run.reviewing
                                ? null
                                : perform(
                                    LimitedMovesRun.pressAction(r * n + c),
                                  ),
                            child: Semantics(
                              excludeSemantics: true,
                              label: copy.limitedMovesLight(
                                r + 1,
                                c + 1,
                                run.lit[r * n + c]
                                    ? copy.limitedMovesOn
                                    : copy.limitedMovesOff,
                              ),
                              child: Icon(
                                run.lit[r * n + c]
                                    ? Icons.lightbulb
                                    : Icons.lightbulb_outline,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (!run.reviewing) ...[
          Text(copy.limitedMovesHelp),
          if (run.left <= 0) Text(copy.limitedMovesOut),
          if (run.exhausted) Text(copy.spatialGridLimit),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: perform(LimitedMovesRun.undoAction),
                child: Text(copy.sokobanUndo),
              ),
              TextButton(
                onPressed: perform(LimitedMovesRun.restartAction),
                child: Text(copy.sokobanRestart),
              ),
            ],
          ),
          OutlinedButton(
            onPressed: perform(LimitedMovesRun.giveUpAction),
            child: Text(copy.sokobanGiveUp),
          ),
        ],
      ],
    );
  }
}
