import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'machine_round.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  TrafficControlRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final scenario = run.scenario;
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.trafficControlPrompt,
    solved: copy.trafficControlCorrect,
    failed: copy.trafficControlIncorrect,
    note: run.queues == null
        ? copy.trafficControlJammed
        : run.exhausted
        ? copy.spatialGridLimit
        : copy.trafficControlHelp,
    exhausted: run.exhausted,
    undo: (copy.sokobanUndo, TrafficControlRun.undoAction),
    quiet: [
      (copy.sokobanRestart, TrafficControlRun.restartAction),
      (copy.sokobanGiveUp, TrafficControlRun.giveUpAction),
    ],
    minBoard: 336,
    board: (send, press) => LayoutBuilder(
      builder: (context, box) {
        final keys = PlayPad(
          size: 18,
          direction: Directionality.of(context),
          face: PlayTheme.of(context).face(run.round),
          rows: [
            [
              for (final (phase, icon, text) in [
                (
                  Phase.northSouth,
                  Icons.swap_vert_rounded,
                  copy.trafficControlGreenNorthSouth,
                ),
                (
                  Phase.eastWest,
                  Icons.swap_horiz_rounded,
                  copy.trafficControlGreenEastWest,
                ),
              ])
                PadKey(
                  label: text,
                  onTap: press(TrafficControlRun.phaseAction(phase)),
                  child: (ink) => Row(
                    children: [
                      const SizedBox(width: 6),
                      Icon(icon, color: ink, size: 30),
                      Expanded(
                        child: PieceText(
                          text,
                          color: ink,
                          size: 17,
                          pad: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        );
        final crossing = _Crossing(run: run);
        final plan = _Arrivals(run: run);
        if (PlayFrame.sideways(context)) {
          return Row(
            spacing: 12,
            children: [
              Expanded(flex: 4, child: crossing),
              Expanded(
                flex: 6,
                child: Column(
                  spacing: 8,
                  children: [
                    Expanded(child: plan),
                    SizedBox(height: 60, child: keys),
                  ],
                ),
              ),
            ],
          );
        }
        return Column(
          spacing: 10,
          children: [
            SizedBox(
              height: (box.maxHeight * .27).clamp(110, 170),
              child: Center(
                child: SizedBox(
                  width: math.min(box.maxWidth, scenario.ticks * 54 + 40),
                  child: plan,
                ),
              ),
            ),
            Expanded(child: crossing),
            SizedBox(height: 64, child: keys),
          ],
        );
      },
    ),
  );
}

const _laneIcons = [
  Icons.arrow_downward_rounded,
  Icons.arrow_back_rounded,
  Icons.arrow_upward_rounded,
  Icons.arrow_forward_rounded,
];

/// When cars come, lane by lane; the step that is next is lit.
class _Arrivals extends StatelessWidget {
  const _Arrivals({required this.run});

  final TrafficControlRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final scenario = run.scenario;
    final names = laneNames(copy);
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
    Widget column(int t) {
      final next = t == run.tick && !run.reviewing;
      final ink = next ? PlayTone.onFace : tone.ink;
      return Opacity(
        opacity: t < run.tick ? .45 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: next ? PlayTone.lit : null,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Column(
            children: [
              Expanded(child: CellText('${t + 1}', ink, size: .74)),
              for (var lane = 0; lane < laneCount; lane++)
                Expanded(
                  child: scenario.arrivals[t][lane] > 0
                      ? CellIcon(Icons.directions_car_rounded, ink, size: .86)
                      : Center(
                          child: SizedBox.square(
                            dimension: 4,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: ink.withValues(alpha: .4),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                ),
            ],
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      label: copy.trafficControlArrivals(schedule),
      excludeSemantics: true,
      child: PlayWell(
        radius: 16,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 5, 8, 5),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                SizedBox(
                  width: 30,
                  child: Column(
                    children: [
                      const Expanded(child: SizedBox()),
                      for (final icon in _laneIcons)
                        Expanded(child: CellIcon(icon, tone.ink, size: .8)),
                    ],
                  ),
                ),
                for (var t = 0; t < scenario.ticks; t++)
                  Expanded(child: column(t)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The crossing from above with the cars that wait in each lane and the
/// places each lane has.
class _Crossing extends StatelessWidget {
  const _Crossing({required this.run});

  final TrafficControlRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final names = laneNames(copy);
    final queues = run.queues;
    final capacity = run.scenario.capacity;
    return Semantics(
      container: true,
      liveRegion: true,
      label: copy.trafficControlStatus(
        run.tick,
        run.scenario.ticks,
        queues == null
            ? copy.trafficControlJammed
            : [
                for (var lane = 0; lane < laneCount; lane++)
                  copy.trafficControlQueue(names[lane], queues[lane]),
              ].join(', '),
        capacity,
      ),
      excludeSemantics: true,
      // As wide as the page: a low crossing has longer roads east and west.
      child: LayoutBuilder(
        builder: (context, box) => PlayScene(
          most: 560,
          aspect: (box.maxWidth / math.max(box.maxHeight, 40)).clamp(1.0, 2.2),
          pad: 0,
          painter: (size, tone) =>
              _RoadsPainter(tone, _RoadsPainter.plan(size, capacity).road),
          layers: (size) {
            final (:road, :car) = _RoadsPainter.plan(size, capacity);
            // Two cars stand beside each other; the front pair goes first.
            Offset place(int lane, int i) {
              final far = road / 2 + 7 + car / 2 + (i ~/ 2) * (car + 3);
              final side = i == capacity - 1 && i.isEven
                  ? 0.0
                  : (i.isEven ? -1 : 1) * (car + 3) / 2;
              final middle = size.center(Offset.zero);
              return switch (lane) {
                0 => middle + Offset(side, -far),
                1 => middle + Offset(far, side),
                2 => middle + Offset(side, far),
                _ => middle + Offset(-far, side),
              };
            }

            return [
              for (var lane = 0; lane < laneCount; lane++)
                for (var i = 0; i < capacity; i++)
                  Positioned.fromRect(
                    rect: Rect.fromCenter(
                      center: place(lane, i),
                      width: car,
                      height: car,
                    ),
                    child: _Place(
                      waiting: queues != null && i < queues[lane],
                      jammed: queues == null,
                      turns: lane,
                      graded: run.reviewing,
                    ),
                  ),
            ];
          },
        ),
      ),
    );
  }
}

class _Place extends StatelessWidget {
  const _Place({
    required this.waiting,
    required this.jammed,
    required this.turns,
    required this.graded,
  });

  final bool waiting, jammed, graded;
  final int turns;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    if (!waiting && !jammed) {
      return DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: tone.ink.withValues(alpha: .35), width: 2),
          borderRadius: BorderRadius.circular(9),
        ),
      );
    }
    final bad = jammed || graded;
    final ink = bad ? PlayTone.onVerdict : PlayTone.onFace;
    return SceneSlab(
      face: bad ? PlayTone.wrong : PlayTone.pop,
      child: jammed
          ? const VerdictMark(false, 1, PlayTone.onVerdict, 16)
          : RotatedBox(
              // The front of the car looks at the crossing.
              quarterTurns: (turns + 2) % 4,
              child: CellIcon(Icons.navigation_rounded, ink, size: .72),
            ),
    );
  }
}

class _RoadsPainter extends CustomPainter {
  const _RoadsPainter(this.tone, this.road);

  final PlayTone tone;
  final double road;

  /// The largest car with which a lane fits between the crossing and the
  /// edge, two cars to a row, and the road that holds two of them.
  static ({double road, double car}) plan(Size size, int capacity) {
    final ranks = (capacity / 2).ceil();
    final car = math.min(
      58.0,
      (size.shortestSide - 11 - 2 * (ranks * 3 + 9)) / (2 + 2 * ranks),
    );
    return (road: 2 * car + 11, car: car);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    final face = Paint()..color = tone.ground;
    canvas
      ..drawRect(
        Rect.fromCenter(center: middle, width: size.width, height: road),
        face,
      )
      ..drawRect(
        Rect.fromCenter(center: middle, width: road, height: size.height),
        face,
      );
    // Stop lines round the crossing.
    final line = Paint()
      ..color = tone.ink
      ..strokeWidth = 4;
    final half = road / 2 + 2, edge = road / 2 - 3;
    canvas
      ..drawLine(
        middle + Offset(-edge, -half),
        middle + Offset(edge, -half),
        line,
      )
      ..drawLine(
        middle + Offset(-edge, half),
        middle + Offset(edge, half),
        line,
      )
      ..drawLine(
        middle + Offset(-half, -edge),
        middle + Offset(-half, edge),
        line,
      )
      ..drawLine(
        middle + Offset(half, -edge),
        middle + Offset(half, edge),
        line,
      );
  }

  @override
  bool shouldRepaint(_RoadsPainter old) => old.tone != tone || old.road != road;
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
