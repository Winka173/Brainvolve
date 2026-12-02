import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'river_crossing_rules.dart';
import 'river_crossing_session.dart';

class RiverCrossingScreen extends StatelessWidget {
  const RiverCrossingScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final RiverCrossingStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      RiverCrossingRun,
      RiverCrossingSession,
      RiverCrossingConflict
    >(
      initialSeed: initialSeed,
      title: copy.riverCrossingTitle,
      introduction: copy.riverCrossingIntro,
      resultTitle: copy.riverCrossingResult,
      resultSummary: (copy, run) => copy.riverCrossingCompleted(run.roundCount),
      tierDescription: (index) {
        final tier = RiverCrossingTier.values[index];
        return copy.riverCrossingScope(
          tier.rounds,
          tier.passengers,
          tier.seats,
        );
      },
      practice: () => RiverCrossingRun(RiverCrossingDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeRiverCrossing,
        latest: store.latestRiverCrossing,
        start: (seed, tier) => store.startRiverCrossing(
          seed: seed,
          tier: RiverCrossingTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveRiverCrossing(session, action, activeMs: elapsed),
        saveTime: store.saveRiverCrossingTime,
        discard: store.discardRiverCrossing,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  RiverCrossingRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final puzzle = run.puzzle;
  final ferryAtArrival = run.position.ferryAtArrival;
  final selecting = [
    for (var index = 0; index < puzzle.tier.passengers; index++)
      if (run.aboard(index)) index,
  ];
  final risk = run.unsafePair;
  final canCross = run.canApply(RiverCrossingRun.crossAction);
  return [
    ChoiceHeading(copy.riverCrossingMap),
    const SizedBox(height: 8),
    _Bank(arrival: false, run: run, activate: act),
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.secondaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Wrap(
            spacing: 9,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.directions_boat_outlined,
                  color: colors.onSecondaryContainer,
                ),
              ),
              Text(
                copy.riverCrossingFerry(
                  ferryAtArrival
                      ? copy.riverCrossingFar
                      : copy.riverCrossingNear,
                  selecting.length,
                  puzzle.tier.seats,
                ),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    _Bank(arrival: true, run: run, activate: act),
    const SizedBox(height: 11),
    Text(copy.riverCrossingEffort(run.effort, puzzle.tier.minimum)),
    if (run.reviewing) ...[
      const SizedBox(height: 5),
      ChoiceHeading(copy.riverCrossingArrived(run.roundPoints)),
    ] else ...[
      if (risk != null)
        Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              copy.riverCrossingUnsafe(
                _name(copy, risk.$1),
                _name(copy, risk.$2),
              ),
              style: theme.textTheme.bodyMedium?.copyWith(color: colors.error),
            ),
          ),
        ),
      const SizedBox(height: 7),
      Wrap(
        spacing: 8,
        children: [
          FilledButton(
            onPressed: act != null && canCross
                ? () => act(RiverCrossingRun.crossAction)
                : null,
            child: Text(
              selecting.isEmpty
                  ? copy.riverCrossingEmptyTrip
                  : copy.riverCrossingCross,
            ),
          ),
          TextButton(
            onPressed: act != null && run.canApply(RiverCrossingRun.undoAction)
                ? () => act(RiverCrossingRun.undoAction)
                : null,
            child: Text(copy.riverCrossingUndo),
          ),
        ],
      ),
    ],
    const SizedBox(height: 13),
    ChoiceHeading(copy.riverCrossingSafety),
    const SizedBox(height: 3),
    Text(copy.riverCrossingRule),
    for (final pair in puzzle.incompatible)
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          copy.riverCrossingPair(_name(copy, pair.$1), _name(copy, pair.$2)),
        ),
      ),
  ];
}

class _Bank extends StatelessWidget {
  const _Bank({
    required this.arrival,
    required this.run,
    required this.activate,
  });

  final bool arrival;
  final RiverCrossingRun run;
  final ValueChanged<String>? activate;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final supervised = arrival == run.position.ferryAtArrival;
    final here = [
      for (var index = 0; index < run.puzzle.tier.passengers; index++)
        if (run.puzzle.has(run.position.arrival, index) == arrival) index,
    ];
    final name = arrival ? copy.riverCrossingFar : copy.riverCrossingNear;
    final description = here.isEmpty
        ? copy.riverCrossingNoPassengers
        : here.map((index) => _name(copy, index)).join(', ');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: theme.textTheme.titleMedium),
            const SizedBox(height: 3),
            Text(copy.riverCrossingPassengers(description)),
            if (supervised && !run.reviewing)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final passenger in here)
                      MergeSemantics(
                        child: Semantics(
                          checked: run.aboard(passenger),
                          child: OutlinedButton(
                            onPressed:
                                activate != null &&
                                    run.canApply(
                                      RiverCrossingRun.toggle(passenger),
                                    )
                                ? () => activate!(
                                    RiverCrossingRun.toggle(passenger),
                                  )
                                : null,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: run.aboard(passenger)
                                  ? colors.primaryContainer
                                  : null,
                              minimumSize: const Size(58, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(child: Text(_name(copy, passenger))),
                                if (run.aboard(passenger)) ...[
                                  const SizedBox(width: 3),
                                  const Icon(Icons.check_rounded, size: 14),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _name(AppLocalizations copy, int passenger) => switch (passenger) {
  0 => copy.riverCrossingMoss,
  1 => copy.riverCrossingClover,
  2 => copy.riverCrossingFern,
  3 => copy.riverCrossingSage,
  4 => copy.riverCrossingBramble,
  _ => copy.riverCrossingReed,
};
