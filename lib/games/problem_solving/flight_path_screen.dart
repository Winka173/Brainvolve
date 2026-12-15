import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'flight_path_rules.dart';
import 'flight_path_session.dart';

class FlightPathScreen extends StatelessWidget {
  const FlightPathScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final FlightPathStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      FlightPathRun,
      FlightPathSession,
      FlightPathConflict
    >(
      initialSeed: initialSeed,
      title: copy.flightPathTitle,
      introduction: copy.flightPathIntro,
      resultTitle: copy.flightPathResult,
      resultSummary: (copy, run) =>
          copy.flightPathSummary(run.landedTotal, run.planeTotal),
      tierDescription: (index) {
        final tier = FlightPathTier.values[index];
        return copy.flightPathScope(tier.rounds, tier.size, tier.planes);
      },
      practice: () => FlightPathRun(FlightPathDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeFlightPath,
        latest: store.latestFlightPath,
        start: (seed, tier) => store.startFlightPath(
          seed: seed,
          tier: FlightPathTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveFlightPath(session, action, activeMs: elapsed),
        saveTime: store.saveFlightPathTime,
        discard: store.discardFlightPath,
      ),
    );
  }
}

const _planeColours = [Color(0xffef4444), Color(0xff3b82f6), Color(0xff16a34a)];

List<Widget> _board(
  BuildContext context,
  FlightPathRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final scheme = Theme.of(context).colorScheme;
  final map = run.map;
  final n = map.size;
  final input = run.reviewing ? null : act;
  final names = copy.flightPathColours.split('|');
  String headingName(int h) => copy.flightPathHeadings.split('|')[h];
  return [
    Semantics(
      liveRegion: true,
      child: ChoiceHeading(
        run.reviewing
            ? (run.correct ? copy.flightPathAllLanded : copy.flightPathEnded)
            : copy.flightPathTurns(run.turnsLeft),
      ),
    ),
    const SizedBox(height: 12),
    LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(constraints.maxWidth, 360.0);
        final cell = size / n;
        return Center(
          child: Semantics(
            container: true,
            label: [
              for (var i = 0; i < run.planes.length; i++)
                copy.flightPathPlaneStatus(
                  names[i],
                  run.planes[i].cell ~/ n + 1,
                  run.planes[i].cell % n + 1,
                  headingName(run.planes[i].heading),
                  map.runways[i] ~/ n + 1,
                  map.runways[i] % n + 1,
                ),
            ].join('. '),
            excludeSemantics: true,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: const Color(0xffdbeafe),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                children: [
                  for (var i = 0; i < map.runways.length; i++)
                    Positioned(
                      left: (map.runways[i] % n) * cell,
                      top: (map.runways[i] ~/ n) * cell,
                      width: cell,
                      height: cell,
                      child: Container(
                        margin: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: _planeColours[i].withValues(alpha: .25),
                          border: Border.all(color: _planeColours[i], width: 2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(
                          Icons.flight_land_rounded,
                          color: _planeColours[i],
                        ),
                      ),
                    ),
                  for (var i = 0; i < run.planes.length; i++)
                    if (run.states[i] == PlaneState.flying)
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 260),
                        left: (run.planes[i].cell % n) * cell,
                        top: (run.planes[i].cell ~/ n) * cell,
                        width: cell,
                        height: cell,
                        child: AnimatedRotation(
                          duration: const Duration(milliseconds: 200),
                          turns: run.planes[i].heading / 4,
                          child: Icon(
                            Icons.flight_rounded,
                            size: cell * .8,
                            color: _planeColours[i],
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        );
      },
    ),
    const SizedBox(height: 12),
    for (var i = 0; i < run.planes.length; i++)
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            Icon(Icons.flight_rounded, color: _planeColours[i]),
            const SizedBox(width: 6),
            Expanded(
              child: Text(switch (run.states[i]) {
                PlaneState.landed => copy.flightPathLanded(names[i]),
                PlaneState.crashed => copy.flightPathCrashed(names[i]),
                PlaneState.flying => names[i],
              }),
            ),
            IconButton.outlined(
              tooltip: copy.flightPathTurnLeft(names[i]),
              onPressed:
                  input != null &&
                      run.canApply(FlightPathRun.turnAction(i, right: false))
                  ? () => input(FlightPathRun.turnAction(i, right: false))
                  : null,
              icon: const Icon(Icons.turn_left_rounded),
            ),
            IconButton.outlined(
              tooltip: copy.flightPathTurnRight(names[i]),
              onPressed:
                  input != null &&
                      run.canApply(FlightPathRun.turnAction(i, right: true))
                  ? () => input(FlightPathRun.turnAction(i, right: true))
                  : null,
              icon: const Icon(Icons.turn_right_rounded),
            ),
          ],
        ),
      ),
    if (!run.reviewing)
      FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: scheme.primary),
        onPressed: input != null ? () => input(FlightPathRun.waitAction) : null,
        icon: const Icon(Icons.arrow_upward_rounded),
        label: Text(copy.flightPathStraight),
      ),
  ];
}
