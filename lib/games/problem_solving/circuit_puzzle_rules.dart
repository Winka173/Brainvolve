import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum CircuitPuzzleTier {
  starter(rounds: 5, switches: 2, gates: 1, lamps: 1),
  standard(rounds: 6, switches: 3, gates: 3, lamps: 2),
  advanced(rounds: 6, switches: 4, gates: 5, lamps: 2);

  const CircuitPuzzleTier({
    required this.rounds,
    required this.switches,
    required this.gates,
    required this.lamps,
  });

  final int rounds;
  final int switches;
  final int gates;
  final int lamps;
}

enum GateKind { and, or, xor, not }

/// A signal source: switch [index] when [gate] is false, otherwise gate.
typedef Wire = ({bool gate, int index});

final class Gate {
  const Gate(this.kind, this.inputs);

  final GateKind kind;
  final List<Wire> inputs;
}

final class Circuit {
  Circuit({
    required this.switches,
    required Iterable<Gate> gates,
    required Iterable<Wire> lamps,
    required Iterable<bool> targets,
  }) : gates = List.unmodifiable(gates),
       lamps = List.unmodifiable(lamps),
       targets = List.unmodifiable(targets);

  final int switches;
  final List<Gate> gates;

  /// The wire each lamp shows.
  final List<Wire> lamps;

  /// Whether each lamp must end on or off.
  final List<bool> targets;

  /// Simulates every gate in order for the switch settings [on].
  List<bool> lampValues(List<bool> on) {
    final values = <bool>[];
    bool read(Wire w) => w.gate ? values[w.index] : on[w.index];
    for (final gate in gates) {
      final a = read(gate.inputs.first);
      values.add(switch (gate.kind) {
        GateKind.not => !a,
        GateKind.and => a && read(gate.inputs[1]),
        GateKind.or => a || read(gate.inputs[1]),
        GateKind.xor => a != read(gate.inputs[1]),
      });
    }
    return [for (final lamp in lamps) read(lamp)];
  }

  bool meets(List<bool> on) {
    final values = lampValues(on);
    return [
      for (var i = 0; i < lamps.length; i++) values[i] == targets[i],
    ].every((ok) => ok);
  }
}

final class CircuitPuzzleDeck {
  CircuitPuzzleDeck({required int seed, required this.tier})
    : circuits = _generate(seed, tier);

  CircuitPuzzleDeck.practice()
    : tier = CircuitPuzzleTier.starter,
      circuits = List.unmodifiable([
        Circuit(
          switches: 2,
          gates: const [
            Gate(GateKind.and, [
              (gate: false, index: 0),
              (gate: false, index: 1),
            ]),
          ],
          lamps: const [(gate: true, index: 0)],
          targets: const [true],
        ),
      ]);

  static const gameId = 'PRB10';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final CircuitPuzzleTier tier;
  final List<Circuit> circuits;

  static List<Circuit> _generate(int seed, CircuitPuzzleTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  /// All switch settings, as lists of on and off.
  static List<List<bool>> settings(int switches) => [
    for (var mask = 0; mask < 1 << switches; mask++)
      [for (var i = 0; i < switches; i++) mask >> i & 1 == 1],
  ];

  static Circuit _build(SeededRandom random, CircuitPuzzleTier tier) {
    while (true) {
      final gates = <Gate>[];
      Wire pick() {
        final choices = tier.switches + gates.length;
        final i = random.next(choices);
        return i < tier.switches
            ? (gate: false, index: i)
            : (gate: true, index: i - tier.switches);
      }

      for (var g = 0; g < tier.gates; g++) {
        final kind =
            GateKind.values[random.next(g == 0 && tier.gates == 1 ? 3 : 4)];
        final a = pick();
        var b = pick();
        for (var tries = 0; b == a && tries < 6; tries++) {
          b = pick();
        }
        if (kind != GateKind.not && a == b) continue;
        gates.add(Gate(kind, kind == GateKind.not ? [a] : [a, b]));
      }
      if (gates.length < tier.gates) continue;
      // Lamps watch the last gates, so every gate can matter.
      final lamps = [
        for (var l = 0; l < tier.lamps; l++)
          (gate: true, index: tier.gates - 1 - l),
      ];
      final probe = Circuit(
        switches: tier.switches,
        gates: gates,
        lamps: lamps,
        targets: List.filled(tier.lamps, true),
      );
      final all = settings(tier.switches);
      final planted = all[random.next(all.length)];
      final targets = probe.lampValues(planted);
      final circuit = Circuit(
        switches: tier.switches,
        gates: gates,
        lamps: lamps,
        targets: targets,
      );
      final solutions = all.where(circuit.meets).length;
      // The start, all off, must not already work, and above Starter the
      // answer must not be every switch on, nor most settings.
      if (circuit.meets(List.filled(tier.switches, false))) continue;
      if (tier != CircuitPuzzleTier.starter) {
        if (circuit.meets(List.filled(tier.switches, true))) continue;
        if (solutions * 2 > all.length) continue;
        // Every switch must change some lamp in some setting.
        final matters = [
          for (var s = 0; s < tier.switches; s++)
            all.any((on) {
              final flipped = [...on]..[s] = !on[s];
              return circuit.lampValues(on).toString() !=
                  circuit.lampValues(flipped).toString();
            }),
        ];
        if (matters.contains(false)) continue;
      }
      return circuit;
    }
  }
}

final class CircuitPuzzleRun implements RoundRun {
  CircuitPuzzleRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const editLimit = 100;
  static const _switchBase = 0x0C00;
  static String switchAction(int index) =>
      String.fromCharCode(_switchBase + index);

  final CircuitPuzzleDeck deck;
  final _on = <bool>[];
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  Circuit get circuit => deck.circuits[round];
  List<bool> get on => List.unmodifiable(_on);
  List<bool> get lit => circuit.lampValues(_on);
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.circuits.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && circuit.meets(_on);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return true;
    if (exhausted || action.length != 1) return false;
    final s = action.codeUnitAt(0) - _switchBase;
    return s >= 0 && s < _on.length;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _reset();
      case checkAction:
        _reviewing = true;
        if (correct) _totalCorrect++;
      default:
        _edits++;
        final s = action.codeUnitAt(0) - _switchBase;
        _on[s] = !_on[s];
    }
    return true;
  }

  void _reset() {
    _on
      ..clear()
      ..addAll(List.filled(circuit.switches, false));
    _edits = 0;
  }
}
