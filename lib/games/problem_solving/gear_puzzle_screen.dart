import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'gear_puzzle_rules.dart';
import 'gear_puzzle_session.dart';

class GearPuzzleScreen extends StatelessWidget {
  const GearPuzzleScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final GearPuzzleStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      GearPuzzleRun,
      GearPuzzleSession,
      GearPuzzleConflict
    >(
      initialSeed: initialSeed,
      title: copy.gearPuzzleTitle,
      introduction: copy.gearPuzzleIntro,
      resultTitle: copy.gearPuzzleResult,
      resultSummary: (copy, run) =>
          copy.gearPuzzleSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = GearPuzzleTier.values[index];
        return copy.gearPuzzleScope(tier.rounds, tier.axles);
      },
      practice: () => GearPuzzleRun(GearPuzzleDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _GearBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeGearPuzzle,
        latest: store.latestGearPuzzle,
        start: (seed, tier) => store.startGearPuzzle(
          seed: seed,
          tier: GearPuzzleTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveGearPuzzle(session, action, activeMs: elapsed),
        saveTime: store.saveGearPuzzleTime,
        discard: store.discardGearPuzzle,
      ),
    );
  }
}

String turnText(AppLocalizations copy, Turn turn) => copy.gearPuzzleTurn(
  turn.under == 1 ? '${turn.over}' : '${turn.over}/${turn.under}',
  turn.clockwise ? copy.gearPuzzleClockwise : copy.gearPuzzleAnticlockwise,
);

class _GearBoard extends StatelessWidget {
  const _GearBoard(this.run, this.submit);

  final GearPuzzleRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    final matches = run.turn == puzzle.target;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.gearPuzzlePrompt(turnText(copy, puzzle.target))
              : run.correct
              ? copy.gearPuzzleCorrect
              : copy.gearPuzzleIncorrect(turnText(copy, puzzle.target)),
        ),
        const SizedBox(height: 6),
        Text(copy.gearPuzzleDriver(puzzle.driver)),
        const SizedBox(height: 6),
        for (var a = 0; a < puzzle.axles; a++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border.all(color: colors.outlineVariant),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(copy.gearPuzzleAxle(a + 1)),
                  for (final slot in [
                    2 * a,
                    if (a < puzzle.axles - 1) 2 * a + 1,
                  ])
                    OutlinedButton.icon(
                      onPressed: run.reviewing
                          ? null
                          : perform(GearPuzzleRun.slotAction(slot)),
                      icon: const Icon(Icons.settings),
                      label: Text(
                        slot.isEven
                            ? copy.gearPuzzleInput(gearSizes[run.teeth[slot]])
                            : copy.gearPuzzleOutput(gearSizes[run.teeth[slot]]),
                      ),
                    ),
                ],
              ),
            ),
          ),
        if (puzzle.axles > 0 && !run.reviewing)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: run.idler,
            onChanged: perform(GearPuzzleRun.idlerAction) == null
                ? null
                : (_) => perform(GearPuzzleRun.idlerAction)!(),
            title: Text(copy.gearPuzzleIdler),
          ),
        Semantics(
          liveRegion: true,
          child: Text(
            copy.gearPuzzleNow(turnText(copy, run.turn)),
            style: TextStyle(
              color: matches ? colors.primary : null,
              fontWeight: matches ? FontWeight.bold : null,
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (!run.reviewing) ...[
          Text(copy.gearPuzzleHelp),
          if (run.exhausted) Text(copy.spatialGridLimit),
          const SizedBox(height: 6),
          FilledButton(
            onPressed: perform(GearPuzzleRun.checkAction),
            child: Text(copy.gearPuzzleCheck),
          ),
        ],
      ],
    );
  }
}
