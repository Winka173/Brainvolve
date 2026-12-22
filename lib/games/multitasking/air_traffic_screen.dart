import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'air_traffic_rules.dart';
import 'air_traffic_session.dart';

class AirTrafficScreen extends StatelessWidget {
  const AirTrafficScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final AirTrafficStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      AirTrafficRun,
      AirTrafficSession,
      AirTrafficConflict
    >(
      initialSeed: initialSeed,
      title: copy.airTrafficTitle,
      introduction: copy.airTrafficIntro,
      resultTitle: copy.airTrafficResult,
      resultSummary: (copy, run) =>
          copy.airTrafficSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = AirTrafficTier.values[index];
        return copy.airTrafficScope(tier.rounds, tier.planes, tier.maxHold);
      },
      practice: () => AirTrafficRun(AirTrafficDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeAirTraffic,
        latest: store.latestAirTraffic,
        start: (seed, tier) => store.startAirTraffic(
          seed: seed,
          tier: AirTrafficTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveAirTraffic(session, action, activeMs: elapsed),
        saveTime: store.saveAirTrafficTime,
        discard: store.discardAirTraffic,
      ),
    );
  }
}

String planeName(int i) => String.fromCharCode(65 + i);

List<String> headingNames(AppLocalizations copy) => [
  copy.directionRushUp,
  copy.directionRushRight,
  copy.directionRushDown,
  copy.directionRushLeft,
];

const _tickMs = 240;

PlayRound _play(
  BuildContext context,
  AirTrafficRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final space = run.space;
  final names = headingNames(copy);
  final conflict = run.conflict;
  final ticks = space.maxHold + space.size + 1;
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.airTrafficPrompt,
    solved: copy.airTrafficCorrect,
    failed: copy.airTrafficIncorrect,
    note: conflict == null
        ? copy.airTrafficClear
        : copy.airTrafficConflictAt(
            planeName(conflict.a),
            planeName(conflict.b),
            conflict.tick,
            conflict.cell.$1 + 1,
            conflict.cell.$2 + 1,
          ),
    noteLines: 2,
    help: copy.airTrafficHelp(space.maxHold),
    exhausted: run.exhausted,
    check: (copy.airTrafficCheck, AirTrafficRun.checkAction),
    minBoard: 350,
    // The flight is shown to its end.
    hold: Motion.still(context) ? 1500 : ticks * _tickMs + 500,
    board: (send, press) => BoardAndPad(
      padHeight: 70,
      board: _Sky(key: ValueKey(run.round), run: run),
      pad: (_) => PlayPad(
        gap: 7,
        rows: [
          [
            for (final (i, plane) in space.planes.indexed)
              PadKey(
                face: PlayTone.letter(i),
                tapKey: actionKey(AirTrafficRun.holdAction(i)),
                onTap: press(AirTrafficRun.holdAction(i)),
                label: copy.airTrafficPlane(
                  planeName(i),
                  plane.start.$1 + 1,
                  plane.start.$2 + 1,
                  names[plane.heading],
                  run.holds[i],
                ),
                child: (ink) => _Hold(
                  name: planeName(i),
                  heading: plane.heading,
                  hold: run.holds[i],
                  most: space.maxHold,
                  ink: ink,
                ),
              ),
          ],
        ],
      ),
    ),
  );
}

/// A plane's key: its letter and way, and a bar for every tick it waits.
class _Hold extends StatelessWidget {
  const _Hold({
    required this.name,
    required this.heading,
    required this.hold,
    required this.most,
    required this.ink,
  });

  final String name;
  final int heading, hold, most;
  final Color ink;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        flex: 5,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          textDirection: TextDirection.ltr,
          children: [
            Flexible(child: CellText(name, ink, size: .86)),
            Flexible(
              child: RotatedBox(
                quarterTurns: heading,
                child: CellIcon(Icons.flight_rounded, ink, size: .72),
              ),
            ),
          ],
        ),
      ),
      Expanded(
        flex: 2,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          textDirection: TextDirection.ltr,
          spacing: 3,
          children: [
            for (var i = 0; i < most; i++)
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: i < hold ? ink : null,
                  border: Border.all(color: ink, width: 2),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

/// The sky with every route. Once released the planes fly it, tick by tick,
/// up to where two of them meet.
class _Sky extends StatefulWidget {
  const _Sky({super.key, required this.run});

  final AirTrafficRun run;

  @override
  State<_Sky> createState() => _SkyState();
}

class _SkyState extends State<_Sky> with SingleTickerProviderStateMixin {
  late final int _end = widget.run.space.maxHold + widget.run.space.size + 1;
  late final _flight = AnimationController(
    vsync: this,
    upperBound: _end.toDouble(),
    duration: Duration(milliseconds: _end * _tickMs),
  );
  var _released = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _release();
  }

  @override
  void didUpdateWidget(_Sky old) {
    super.didUpdateWidget(old);
    _release();
  }

  void _release() {
    if (_released || !widget.run.reviewing) return;
    _released = true;
    final to = (widget.run.conflict?.tick ?? _end).toDouble();
    if (Motion.still(context)) {
      // Two that meet are shown there; safe ones before they set off.
      _flight.value = widget.run.conflict == null ? 0 : to;
    } else {
      _flight.animateTo(
        to,
        duration: Duration(milliseconds: (to * _tickMs).round()),
      );
    }
  }

  @override
  void dispose() {
    _flight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = playText(context, 20, display: true, height: 1);
    return ExcludeSemantics(
      child: PlayScene(
        painter: (size, tone) => _RoutePainter(widget.run, tone),
        layers: (size) => [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _PlanePainter(
                  widget.run,
                  _flight,
                  style,
                  PlayTheme.of(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Offset _centre(num row, num column, double unit) =>
    Offset((column + .5) * unit, (row + .5) * unit);

class _RoutePainter extends CustomPainter {
  const _RoutePainter(this.run, this.tone);

  final AirTrafficRun run;
  final PlayTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final space = run.space;
    final unit = size.width / space.size;
    for (var i = 0; i < space.size * space.size; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: _centre(i ~/ space.size, i % space.size, unit),
            width: unit - 3,
            height: unit - 3,
          ),
          Radius.circular(unit * .14),
        ),
        Paint()..color = tone.ground,
      );
    }
    for (final (i, plane) in space.planes.indexed) {
      final path = plane.path(space.size);
      final from = _centre(path.first.$1, path.first.$2, unit);
      final to = _centre(path.last.$1, path.last.$2, unit);
      final long = (to - from).distance;
      if (long == 0) continue;
      final way = (to - from) / long;
      // Dashes, side by side where two routes share a lane.
      final aside = Offset(-way.dy, way.dx) * (i.isEven ? 3 : -3);
      for (var d = 0.0; d < long; d += 15) {
        final a = from + aside + way * d;
        final b = from + aside + way * math.min(d + 8, long);
        canvas
          ..drawLine(
            a,
            b,
            Paint()
              ..color = PlayTone.onFace
              ..strokeWidth = 7
              ..strokeCap = StrokeCap.round,
          )
          ..drawLine(
            a,
            b,
            Paint()
              ..color = PlayTone.letter(i)
              ..strokeWidth = 4.5
              ..strokeCap = StrokeCap.round,
          );
      }
    }
    if (run.conflict case final conflict?) {
      final c = _centre(conflict.cell.$1, conflict.cell.$2, unit);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: unit - 3, height: unit - 3),
          Radius.circular(unit * .14),
        ),
        Paint()..color = PlayTone.wrong,
      );
      final r = unit * .2;
      final pen = Paint()
        ..color = PlayTone.onVerdict
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;
      canvas
        ..drawLine(c - Offset(r, r), c + Offset(r, r), pen)
        ..drawLine(c - Offset(r, -r), c + Offset(r, -r), pen);
    }
  }

  @override
  bool shouldRepaint(_RoutePainter old) => true;
}

class _PlanePainter extends CustomPainter {
  _PlanePainter(this.run, this.flight, this.style, this.tone)
    : super(repaint: flight);

  final AirTrafficRun run;
  final Animation<double> flight;
  final TextStyle style;
  final PlayTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final space = run.space;
    final unit = size.width / space.size;
    final time = flight.value;
    final tick = time.floor();
    for (final (i, plane) in space.planes.indexed) {
      final path = plane.path(space.size);
      final step = time - run.holds[i];
      final c = !run.reviewing || step <= 0
          ? _centre(path.first.$1, path.first.$2, unit)
          : () {
              final at = space.at(i, tick, run.holds);
              if (at == null) return null;
              final (dr, dc) = headings[plane.heading];
              final part = time - tick;
              return _centre(at.$1 + dr * part, at.$2 + dc * part, unit);
            }();
      if (c == null) continue;
      canvas
        ..save()
        ..clipRect((Offset.zero & size).inflate(4));
      final r = unit * .4;
      // A drop shape: the point shows the way it flies.
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(plane.heading * math.pi / 2);
      final body = Path()
        ..moveTo(0, -r * 1.22)
        ..lineTo(r * .72, -r * .55)
        ..arcToPoint(
          Offset(-r * .72, -r * .55),
          radius: Radius.circular(r * .92),
          largeArc: true,
        )
        ..close();
      canvas
        ..drawPath(body, Paint()..color = PlayTone.letter(i))
        ..drawPath(
          body,
          Paint()
            ..color = tone.outline ?? PlayTone.onFace
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = 2.5,
        )
        ..restore();
      paintLabel(
        canvas,
        c,
        planeName(i),
        style.copyWith(color: PlayTone.onFace, fontSize: unit * .4),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PlanePainter old) => true;
}
