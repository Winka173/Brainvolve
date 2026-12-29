import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'machine_round.dart';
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
      playRound: _play,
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

const _planeColours = [Color(0xffff8f87), Color(0xff8accff), Color(0xff8fe3a4)];

/// The planes also differ by a sign, on the plane and on its runway.
const _signs = [
  Icons.circle,
  Icons.square_rounded,
  Icons.change_history_rounded,
];

PlayRound _play(
  BuildContext context,
  FlightPathRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final map = run.map;
  final n = map.size;
  final names = copy.flightPathColours.split('|');
  final headings = copy.flightPathHeadings.split('|');
  final count = run.planes.length;
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.flightPathTurns(run.turnsLeft),
    solved: copy.flightPathAllLanded,
    failed: copy.flightPathEnded,
    check: (copy.flightPathStraight, FlightPathRun.waitAction),
    minBoard: 250 + count * 58,
    board: (send, press) => BoardAndPad(
      padHeight: count * 60 - 6,
      pad: (_) => Column(
        spacing: 6,
        children: [
          for (var i = 0; i < count; i++)
            Expanded(
              child: _Controls(
                run: run,
                index: i,
                name: names[i],
                press: press,
              ),
            ),
        ],
      ),
      board: PlayScene(
        pad: 6,
        label: [
          for (var i = 0; i < count; i++)
            copy.flightPathPlaneStatus(
              names[i],
              run.planes[i].cell ~/ n + 1,
              run.planes[i].cell % n + 1,
              headings[run.planes[i].heading],
              map.runways[i] ~/ n + 1,
              map.runways[i] % n + 1,
            ),
        ].join('. '),
        painter: (size, tone) => _SkyPainter(n, tone),
        layers: (size) {
          final cell = size.width / n;
          Rect at(int i) => Rect.fromLTWH(
            (i % n) * cell,
            (i ~/ n) * cell,
            cell,
            cell,
          ).deflate(2);
          final still = Motion.still(context);
          return [
            for (var i = 0; i < map.runways.length; i++)
              Positioned.fromRect(
                rect: at(map.runways[i]),
                child: _Runway(
                  colour: _planeColours[i],
                  sign: _signs[i],
                  landed: run.states[i] == PlaneState.landed,
                ),
              ),
            for (var i = 0; i < count; i++)
              if (run.states[i] != PlaneState.landed)
                AnimatedPositioned.fromRect(
                  key: ValueKey('plane-${run.round}-$i'),
                  duration: still
                      ? Duration.zero
                      : const Duration(milliseconds: 260),
                  rect: at(run.planes[i].cell),
                  child: AnimatedRotation(
                    duration: still
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    turns: run.planes[i].heading / 4,
                    child: _Plane(
                      colour: _planeColours[i],
                      sign: _signs[i],
                      crashed: run.states[i] == PlaneState.crashed,
                    ),
                  ),
                ),
          ];
        },
      ),
    ),
  );
}

/// A plane's name between its two turns.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.run,
    required this.index,
    required this.name,
    required this.press,
  });

  final FlightPathRun run;
  final int index;
  final String name;
  final MachinePress press;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final state = run.states[index];
    PadKey key(bool right) => PadKey(
      icon: right ? Icons.turn_right_rounded : Icons.turn_left_rounded,
      label: right
          ? copy.flightPathTurnRight(name)
          : copy.flightPathTurnLeft(name),
      face: _planeColours[index],
      onTap: press(FlightPathRun.turnAction(index, right: right)),
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Row(
          textDirection: TextDirection.ltr,
          spacing: 10,
          children: [
            Expanded(
              flex: 3,
              child: PlayPad(
                rows: [
                  [key(false)],
                ],
              ),
            ),
            Expanded(
              flex: 5,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  switch (state) {
                    PlaneState.flying => Icon(
                      _signs[index],
                      size: 20,
                      color: tone.ink,
                    ),
                    _ => Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: state == PlaneState.landed
                            ? PlayTone.right
                            : PlayTone.wrong,
                        borderRadius: BorderRadius.circular(
                          state == PlaneState.landed ? 12 : 7,
                        ),
                      ),
                      child: Center(
                        child: VerdictMark(
                          state == PlaneState.landed,
                          1,
                          PlayTone.onVerdict,
                          13,
                        ),
                      ),
                    ),
                  },
                  Flexible(
                    child: PieceText(
                      switch (state) {
                        PlaneState.landed => copy.flightPathLanded(name),
                        PlaneState.crashed => copy.flightPathCrashed(name),
                        PlaneState.flying => name,
                      },
                      color: tone.ink,
                      size: 18,
                      pad: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: PlayPad(
                rows: [
                  [key(true)],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Plane extends StatelessWidget {
  const _Plane({
    required this.colour,
    required this.sign,
    required this.crashed,
  });

  final Color colour;
  final IconData sign;
  final bool crashed;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = box.maxWidth;
      return DecoratedBox(
        decoration: BoxDecoration(
          color: crashed ? PlayTone.wrong : colour,
          shape: BoxShape.circle,
          border: Border.all(color: PlayTone.onFace, width: 2.5),
        ),
        child: crashed
            ? Center(
                child: VerdictMark(false, 1, PlayTone.onVerdict, side * .42),
              )
            : Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.flight_rounded,
                    color: PlayTone.onFace,
                    size: side * .74,
                  ),
                  Positioned(
                    bottom: side * .02,
                    child: Icon(sign, color: PlayTone.onFace, size: side * .2),
                  ),
                ],
              ),
      );
    },
  );
}

/// Where a plane has to land; it keeps the plane's sign and colour.
class _Runway extends StatelessWidget {
  const _Runway({
    required this.colour,
    required this.sign,
    required this.landed,
  });

  final Color colour;
  final IconData sign;
  final bool landed;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = box.maxWidth;
      final ink = landed ? PlayTone.onVerdict : PlayTone.onFace;
      return SceneSlab(
        flat: true,
        face: landed ? PlayTone.right : colour,
        child: landed
            ? VerdictMark(true, 1, ink, side * .42)
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.flight_land_rounded, color: ink, size: side * .54),
                  Icon(sign, color: ink, size: side * .26),
                ],
              ),
      );
    },
  );
}

class _SkyPainter extends CustomPainter {
  const _SkyPainter(this.n, this.tone);

  final int n;
  final PlayTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / n;
    for (var i = 0; i < n * n; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            (i % n) * cell,
            (i ~/ n) * cell,
            cell,
            cell,
          ).deflate(1.5),
          Radius.circular(cell * .16),
        ),
        Paint()..color = tone.ground,
      );
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.n != n || old.tone != tone;
}
