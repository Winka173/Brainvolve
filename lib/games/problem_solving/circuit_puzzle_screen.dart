import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'machine_round.dart';
import 'circuit_puzzle_rules.dart';
import 'circuit_puzzle_session.dart';

class CircuitPuzzleScreen extends StatelessWidget {
  const CircuitPuzzleScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final CircuitPuzzleStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      CircuitPuzzleRun,
      CircuitPuzzleSession,
      CircuitPuzzleConflict
    >(
      initialSeed: initialSeed,
      title: copy.circuitPuzzleTitle,
      introduction: copy.circuitPuzzleIntro,
      resultTitle: copy.circuitPuzzleResult,
      resultSummary: (copy, run) =>
          copy.circuitPuzzleSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = CircuitPuzzleTier.values[index];
        return copy.circuitPuzzleScope(
          tier.rounds,
          tier.switches,
          tier.gates,
          tier.lamps,
        );
      },
      practice: () => CircuitPuzzleRun(CircuitPuzzleDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeCircuitPuzzle,
        latest: store.latestCircuitPuzzle,
        start: (seed, tier) => store.startCircuitPuzzle(
          seed: seed,
          tier: CircuitPuzzleTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveCircuitPuzzle(session, action, activeMs: elapsed),
        saveTime: store.saveCircuitPuzzleTime,
        discard: store.discardCircuitPuzzle,
      ),
    );
  }
}

String switchName(int index) => String.fromCharCode(65 + index);
String gateName(int index) => 'G${index + 1}';
String wireName(Wire wire) =>
    wire.gate ? gateName(wire.index) : switchName(wire.index);

String gateText(AppLocalizations copy, Gate gate) => switch (gate.kind) {
  GateKind.not => copy.circuitPuzzleNot(wireName(gate.inputs.first)),
  GateKind.and => copy.circuitPuzzleAnd(
    wireName(gate.inputs[0]),
    wireName(gate.inputs[1]),
  ),
  GateKind.or => copy.circuitPuzzleOr(
    wireName(gate.inputs[0]),
    wireName(gate.inputs[1]),
  ),
  GateKind.xor => copy.circuitPuzzleXor(
    wireName(gate.inputs[0]),
    wireName(gate.inputs[1]),
  ),
};

PlayRound _play(
  BuildContext context,
  CircuitPuzzleRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.circuitPuzzlePrompt,
    solved: copy.circuitPuzzleCorrect,
    failed: copy.circuitPuzzleIncorrect,
    help: copy.circuitPuzzleHelp,
    exhausted: run.exhausted,
    check: (copy.circuitPuzzleCheck, CircuitPuzzleRun.checkAction),
    minBoard: 200 + _Plan(run.circuit).layers.length * 62 + 44,
    board: (send, press) => _Circuit(run: run, press: press),
  );
}

/// Gates in layers, each above everything it listens to.
class _Plan {
  _Plan(Circuit circuit) {
    final depth = <int>[];
    for (final (g, gate) in circuit.gates.indexed) {
      final level = gate.inputs.fold(
        0,
        (most, wire) =>
            wire.gate ? math.max(most, depth[wire.index] + 1) : most,
      );
      depth.add(level);
      while (layers.length <= level) {
        layers.add([]);
      }
      layers[level].add(g);
    }
  }

  final layers = <List<int>>[];
}

/// The circuit from its switches at the bottom to its lamps at the top. A
/// wire that carries current is thick and lit.
class _Circuit extends StatelessWidget {
  const _Circuit({required this.run, required this.press});

  final CircuitPuzzleRun run;
  final MachinePress press;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final circuit = run.circuit;
    final layers = _Plan(circuit).layers;
    final lit = run.lit;
    String state(bool on) => on ? copy.circuitPuzzleOn : copy.circuitPuzzleOff;
    return LayoutBuilder(
      builder: (context, box) {
        final width = math.min(box.maxWidth, 560.0);
        final height = math.min(box.maxHeight, 230 + layers.length * 100.0);
        return PlayScene(
          aspect: width / math.max(height, 40),
          most: width,
          painter: (size, tone) =>
              _WirePainter(run, tone, _places(size, circuit, layers)),
          spots: (size) {
            final places = _places(size, circuit, layers);
            return [
              for (final (l, lamp) in circuit.lamps.indexed)
                SceneSpot(
                  at: places.lamps[l],
                  live: true,
                  label: copy.circuitPuzzleLamp(
                    l + 1,
                    wireName(lamp),
                    state(circuit.targets[l]),
                    state(lit[l]),
                  ),
                  child: _Lamp(
                    lit: lit[l],
                    target: circuit.targets[l],
                    name: state(circuit.targets[l]),
                    graded: run.reviewing,
                  ),
                ),
              for (final (g, gate) in circuit.gates.indexed)
                SceneSpot(
                  at: places.gates[g],
                  label: copy.circuitPuzzleGate(
                    gateName(g),
                    gateText(copy, gate),
                  ),
                  child: _GateCard(
                    name: gateName(g),
                    text: gateText(copy, gate),
                  ),
                ),
              for (var s = 0; s < circuit.switches; s++)
                SceneSpot(
                  at: places.switches[s],
                  selected: run.on[s],
                  label: copy.circuitPuzzleSwitch(
                    switchName(s),
                    state(run.on[s]),
                  ),
                  onTap: press(CircuitPuzzleRun.switchAction(s)),
                  child: _Switch(name: switchName(s), on: run.on[s]),
                ),
            ];
          },
        );
      },
    );
  }

  static ({List<Rect> lamps, List<Rect> gates, List<Rect> switches}) _places(
    Size size,
    Circuit circuit,
    List<List<int>> layers,
  ) {
    const lampHigh = 74.0, switchHigh = 76.0;
    List<Rect> row(int count, double y, double high, double most) {
      final wide = math.min(most, size.width / count - 10);
      return [
        for (var i = 0; i < count; i++)
          Rect.fromCenter(
            center: Offset((i + .5) * size.width / count, y),
            width: wide,
            height: high,
          ),
      ];
    }

    final room = size.height - lampHigh - switchHigh;
    final step = room / layers.length;
    final gates = List.filled(circuit.gates.length, Rect.zero);
    for (final (level, layer) in layers.indexed) {
      final y = size.height - switchHigh - (level + .5) * step;
      final rects = row(layer.length, y, math.min(56, step - 24), 150);
      for (final (i, g) in layer.indexed) {
        gates[g] = rects[i];
      }
    }
    return (
      lamps: row(circuit.lamps.length, lampHigh / 2, lampHigh, 150),
      gates: gates,
      switches: row(
        circuit.switches,
        size.height - switchHigh / 2,
        switchHigh,
        92,
      ),
    );
  }
}

/// A lamp as it is now, beside the flag that says how it should be.
class _Lamp extends StatelessWidget {
  const _Lamp({
    required this.lit,
    required this.target,
    required this.name,
    required this.graded,
  });

  final bool lit, target, graded;
  final String name;

  @override
  Widget build(BuildContext context) {
    final right = lit == target;
    final face = graded
        ? (right ? PlayTone.right : PlayTone.wrong)
        : lit
        ? PlayTone.pop
        : const Color(0xff4a5877);
    final ink = graded || !lit ? PlayTone.onVerdict : PlayTone.onFace;
    return SceneSlab(
      face: face,
      flat: true,
      radius: 18,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 6,
        children: [
          Icon(
            lit ? Icons.lightbulb_rounded : Icons.lightbulb_outline_rounded,
            color: ink,
            size: 38,
          ),
          Flexible(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (graded)
                  SizedBox(
                    height: 22,
                    child: Center(child: VerdictMark(right, 1, ink, 18)),
                  )
                else
                  Icon(Icons.flag_rounded, color: ink, size: 22),
                SizedBox(
                  height: 28,
                  child: PieceText(
                    name,
                    color: ink,
                    size: 21,
                    pad: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GateCard extends StatelessWidget {
  const _GateCard({required this.name, required this.text});

  final String name, text;

  @override
  Widget build(BuildContext context) => CellPiece(
    child: Column(
      children: [
        Expanded(
          flex: 2,
          child: PieceText(
            name,
            color: PlayTone.onFace.withValues(alpha: .72),
            size: 14,
            pad: const EdgeInsets.only(top: 3),
          ),
        ),
        Expanded(
          flex: 3,
          child: PieceText(
            text,
            color: PlayTone.onFace,
            size: 19,
            pad: const EdgeInsets.fromLTRB(4, 0, 4, 4),
          ),
        ),
      ],
    ),
  );
}

/// A switch whose knob is up when it is on.
class _Switch extends StatelessWidget {
  const _Switch({required this.name, required this.on});

  final String name;
  final bool on;

  @override
  Widget build(BuildContext context) => SceneSlab(
    face: on ? PlayTone.lit : PlayTone.plain,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 8,
      children: [
        Text(
          name,
          textScaler: TextScaler.noScaling,
          style: playText(
            context,
            27,
            display: true,
            color: PlayTone.onFace,
            height: 1.1,
          ),
        ),
        Container(
          width: 24,
          height: 44,
          padding: const EdgeInsets.all(3),
          alignment: on ? Alignment.topCenter : Alignment.bottomCenter,
          decoration: BoxDecoration(
            color: on ? PlayTone.onFace : null,
            border: Border.all(color: PlayTone.onFace, width: 2.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: on ? PlayTone.pop : PlayTone.onFace,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    ),
  );
}

class _WirePainter extends CustomPainter {
  const _WirePainter(this.run, this.tone, this.places);

  final CircuitPuzzleRun run;
  final PlayTone tone;
  final ({List<Rect> lamps, List<Rect> gates, List<Rect> switches}) places;

  @override
  void paint(Canvas canvas, Size size) {
    final circuit = run.circuit;
    final values = <bool>[];
    bool read(Wire wire) => wire.gate ? values[wire.index] : run.on[wire.index];
    for (final gate in circuit.gates) {
      values.add(switch (gate.kind) {
        GateKind.not => !read(gate.inputs[0]),
        GateKind.and => read(gate.inputs[0]) && read(gate.inputs[1]),
        GateKind.or => read(gate.inputs[0]) || read(gate.inputs[1]),
        GateKind.xor => read(gate.inputs[0]) != read(gate.inputs[1]),
      });
    }
    final wires = [
      for (final (g, gate) in circuit.gates.indexed)
        for (final (i, wire) in gate.inputs.indexed)
          (
            wire,
            places.gates[g].bottomCenter +
                Offset(
                  gate.inputs.length == 1
                      ? 0
                      : (i == 0 ? -1 : 1) * places.gates[g].width * .24,
                  0,
                ),
          ),
      for (final (l, lamp) in circuit.lamps.indexed)
        (lamp, places.lamps[l].bottomCenter),
    ];
    // Lit wires last, so they lie on top.
    for (final live in const [false, true]) {
      for (final (wire, to) in wires) {
        if (read(wire) != live) continue;
        final from =
            (wire.gate ? places.gates : places.switches)[wire.index].topCenter;
        final bend = (from.dy - to.dy) * .5;
        final path = Path()
          ..moveTo(from.dx, from.dy)
          ..cubicTo(from.dx, from.dy - bend, to.dx, to.dy + bend, to.dx, to.dy);
        void stroke(Color color, double width) => canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = width,
        );
        if (live) {
          stroke(PlayTone.onFace, 10);
          stroke(PlayTone.lit, 6);
        } else {
          stroke(tone.ink.withValues(alpha: .42), 3);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_WirePainter old) => true;
}
