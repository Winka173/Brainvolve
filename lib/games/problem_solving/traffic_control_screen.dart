import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'traffic_control_rules.dart';
import 'traffic_control_session.dart';

class TrafficControlScreen extends StatelessWidget {
  const TrafficControlScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TrafficControlStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      TrafficControlRun,
      TrafficControlSession,
      TrafficControlConflict
    >(
      initialSeed: initialSeed,
      title: copy.trafficControlTitle,
      introduction: copy.trafficControlIntro,
      resultTitle: copy.trafficControlResult,
      resultSummary: (copy, run) =>
          copy.trafficControlSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = TrafficControlTier.values[index];
        return copy.trafficControlScope(tier.rounds, tier.ticks, tier.capacity);
      },
      practice: () => TrafficControlRun(TrafficControlDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _TrafficBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeTrafficControl,
        latest: store.latestTrafficControl,
        start: (seed, tier) => store.startTrafficControl(
          seed: seed,
          tier: TrafficControlTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveTrafficControl(session, action, activeMs: elapsed),
        saveTime: store.saveTrafficControlTime,
        discard: store.discardTrafficControl,
      ),
    );
  }
}

List<String> laneNames(AppLocalizations copy) => [
  copy.trafficControlNorth,
  copy.trafficControlEast,
  copy.trafficControlSouth,
  copy.trafficControlWest,
];

class _TrafficBoard extends StatelessWidget {
  const _TrafficBoard(this.run, this.submit);

  final TrafficControlRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final scenario = run.scenario;
    final names = laneNames(copy);
    final queues = run.queues;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    final schedule = [
      for (var lane = 0; lane < laneCount; lane++)
        copy.trafficControlLaneSchedule(
          names[lane],
          [
            for (var t = 0; t < scenario.ticks; t++)
              if (scenario.arrivals[t][lane] > 0) '${t + 1}',
          ].join(', ').ifEmpty(copy.trafficControlNoCars),
        ),
    ].join('; ');
    final waiting = queues == null
        ? copy.trafficControlJammed
        : [
            for (var lane = 0; lane < laneCount; lane++)
              copy.trafficControlQueue(names[lane], queues[lane]),
          ].join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.trafficControlPrompt
              : run.correct
              ? copy.trafficControlCorrect
              : copy.trafficControlIncorrect,
        ),
        const SizedBox(height: 6),
        Semantics(
          container: true,
          label: copy.trafficControlArrivals(schedule),
          excludeSemantics: true,
          child: Table(
            border: TableBorder.all(color: colors.outlineVariant),
            defaultColumnWidth: const IntrinsicColumnWidth(),
            children: [
              TableRow(
                children: [
                  const SizedBox(),
                  for (var t = 0; t < scenario.ticks; t++)
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: Text(
                        '${t + 1}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: t == run.tick ? FontWeight.bold : null,
                          color: t == run.tick ? colors.primary : null,
                        ),
                      ),
                    ),
                ],
              ),
              for (var lane = 0; lane < laneCount; lane++)
                TableRow(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: Text(names[lane]),
                    ),
                    for (var t = 0; t < scenario.ticks; t++)
                      Padding(
                        padding: const EdgeInsets.all(4),
                        child: scenario.arrivals[t][lane] > 0
                            ? Icon(
                                Icons.directions_car,
                                size: 16,
                                color: colors.primary,
                              )
                            : const SizedBox(width: 16, height: 16),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            copy.trafficControlStatus(
              run.tick,
              scenario.ticks,
              waiting,
              scenario.capacity,
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (!run.reviewing) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: perform(
                  TrafficControlRun.phaseAction(Phase.northSouth),
                ),
                icon: const Icon(Icons.swap_vert),
                label: Text(copy.trafficControlGreenNorthSouth),
              ),
              FilledButton.icon(
                onPressed: perform(
                  TrafficControlRun.phaseAction(Phase.eastWest),
                ),
                icon: const Icon(Icons.swap_horiz),
                label: Text(copy.trafficControlGreenEastWest),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(copy.trafficControlHelp),
          if (run.exhausted) Text(copy.spatialGridLimit),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: perform(TrafficControlRun.undoAction),
                child: Text(copy.sokobanUndo),
              ),
              TextButton(
                onPressed: perform(TrafficControlRun.restartAction),
                child: Text(copy.sokobanRestart),
              ),
            ],
          ),
          OutlinedButton(
            onPressed: perform(TrafficControlRun.giveUpAction),
            child: Text(copy.sokobanGiveUp),
          ),
        ],
      ],
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
