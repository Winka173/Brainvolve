import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../speed/color_rush_screen.dart';
import 'train_dispatcher_rules.dart';
import 'train_dispatcher_session.dart';

class TrainDispatcherScreen extends StatelessWidget {
  const TrainDispatcherScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TrainDispatcherStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      TrainDispatcherRun,
      TrainDispatcherSession,
      TrainDispatcherConflict
    >(
      initialSeed: initialSeed,
      title: copy.trainDispatcherTitle,
      introduction: copy.trainDispatcherIntro,
      resultTitle: copy.trainDispatcherResult,
      resultSummary: (copy, run) =>
          copy.trainDispatcherSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = TrainDispatcherTier.values[index];
        return copy.trainDispatcherScope(
          tier.rounds,
          tier.trains,
          1 << tier.depth,
          tier.slack,
        );
      },
      practice: () => TrainDispatcherRun(TrainDispatcherDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _YardBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeTrainDispatcher,
        latest: store.latestTrainDispatcher,
        start: (seed, tier) => store.startTrainDispatcher(
          seed: seed,
          tier: TrainDispatcherTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveTrainDispatcher(session, action, activeMs: elapsed),
        saveTime: store.saveTrainDispatcherTime,
        discard: store.discardTrainDispatcher,
      ),
    );
  }
}

String colourName(AppLocalizations copy, int colour) =>
    categoryName(copy, RushCategory.values[colour]);

class _YardBoard extends StatelessWidget {
  const _YardBoard(this.run, this.submit);

  final TrainDispatcherRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final yard = run.yard;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    final done = run.next >= yard.trains.length;
    final target = yard.route(run.on);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? (run.failed
                    ? copy.trainDispatcherFailed
                    : done
                    ? copy.trainDispatcherCorrect
                    : copy.trainDispatcherPrompt(
                        run.next + 1,
                        colourName(copy, yard.trains[run.next]),
                      ))
              : run.correct
              ? copy.trainDispatcherCorrect
              : copy.sokobanIncorrect,
        ),
        const SizedBox(height: 4),
        Semantics(
          liveRegion: true,
          child: Text(
            copy.trainDispatcherStatus(
              target + 1,
              colourName(copy, yard.platforms[target]),
              run.flips,
              run.left,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          copy.trainDispatcherQueue(
            [
              for (var t = run.next; t < yard.trains.length; t++)
                colourName(copy, yard.trains[t]),
            ].join(', '),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          copy.trainDispatcherSwitches,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var s = 0; s < yard.switches; s++)
              FilterChip(
                selected: run.on[s],
                onSelected: run.reviewing
                    ? null
                    : (_) => perform(TrainDispatcherRun.flipAction(s))?.call(),
                label: Text(
                  copy.trainDispatcherSwitch(
                    s + 1,
                    run.on[s]
                        ? copy.directionRushRight
                        : copy.directionRushLeft,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          copy.trainDispatcherPlatforms,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var p = 0; p < yard.platforms.length; p++)
              Semantics(
                container: true,
                label: copy.trainDispatcherPlatform(
                  p + 1,
                  colourName(copy, yard.platforms[p]),
                  run.parked[p] == null
                      ? copy.trainDispatcherFree
                      : copy.trainDispatcherTaken,
                ),
                excludeSemantics: true,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: p == target
                          ? colors.primary
                          : colors.outlineVariant,
                      width: p == target ? 3 : 1,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Text('${p + 1}'),
                      RushToken(
                        RushCategory.values[yard.platforms[p]],
                        size: 22,
                      ),
                      Icon(
                        run.parked[p] == null ? Icons.remove : Icons.train,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (!run.reviewing) ...[
          Text(copy.trainDispatcherHelp),
          if (run.exhausted) Text(copy.spatialGridLimit),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: perform(TrainDispatcherRun.undoAction),
                child: Text(copy.sokobanUndo),
              ),
              TextButton(
                onPressed: perform(TrainDispatcherRun.restartAction),
                child: Text(copy.sokobanRestart),
              ),
            ],
          ),
          FilledButton(
            onPressed: perform(TrainDispatcherRun.dispatchAction),
            child: Text(copy.trainDispatcherDispatch),
          ),
          const SizedBox(height: 6),
          OutlinedButton(
            onPressed: perform(TrainDispatcherRun.giveUpAction),
            child: Text(copy.sokobanGiveUp),
          ),
        ],
      ],
    );
  }
}
