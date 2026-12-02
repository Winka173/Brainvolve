import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum LogicGateKind {
  not('n', 1),
  and('a', 2),
  or('o', 2),
  xor('x', 2);

  const LogicGateKind(this.action, this.arity);

  final String action;
  final int arity;

  bool evaluate(bool first, bool second) => switch (this) {
    not => !first,
    and => first && second,
    or => first || second,
    xor => first != second,
  };
}

enum LogicGatesTier {
  starter(6, 2, 2, [LogicGateKind.not, LogicGateKind.and, LogicGateKind.or]),
  standard(6, 3, 3, [LogicGateKind.not, LogicGateKind.and, LogicGateKind.or]),
  advanced(8, 3, 4, LogicGateKind.values);

  const LogicGatesTier(this.rounds, this.inputs, this.budget, this.palette);

  final int rounds;
  final int inputs;
  final int budget;
  final List<LogicGateKind> palette;
}

typedef GateConnection = ({LogicGateKind kind, int first, int? second});

final class LogicCircuitPuzzle {
  const LogicCircuitPuzzle._(this.tier, this.targetMask);

  final LogicGatesTier tier;
  final int targetMask;

  int get rowCount => 1 << tier.inputs;
  bool target(int row) => (targetMask & (1 << row)) != 0;

  static bool input(int row, int signal) => (row & (1 << signal)) != 0;
}

final class LogicGatesDeck {
  LogicGatesDeck({required int seed, required LogicGatesTier tier})
    : puzzles = _generate(seed, tier);

  const LogicGatesDeck.practice()
    : puzzles = const [LogicCircuitPuzzle._(LogicGatesTier.starter, 7)];

  static const gameId = 'LOG13';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<LogicCircuitPuzzle> puzzles;

  // Bit r is the desired output for input assignment r. Each representative
  // requires exactly the tier's gate budget, including under input renaming.
  static const _representatives = {
    LogicGatesTier.starter: [1, 2, 7, 11],
    LogicGatesTier.standard: [1, 2, 7, 8, 14, 42, 87, 127, 138, 174, 247],
    LogicGatesTier.advanced: [
      11,
      22,
      27,
      29,
      47,
      53,
      103,
      104,
      129,
      146,
      173,
      232,
    ],
  };
  static const _permutations = [
    [0, 1, 2],
    [0, 2, 1],
    [1, 0, 2],
    [1, 2, 0],
    [2, 0, 1],
    [2, 1, 0],
  ];

  static List<LogicCircuitPuzzle> _generate(int seed, LogicGatesTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final permutations = tier.inputs == 2
        ? const [
            [0, 1],
            [1, 0],
          ]
        : _permutations;
    final targets = {
      for (final target in _representatives[tier]!)
        for (final permutation in permutations) _permute(target, permutation),
    }.toList();
    SeededRandom(seed).shuffle(targets);
    return List.unmodifiable(
      targets
          .take(tier.rounds)
          .map((target) => LogicCircuitPuzzle._(tier, target)),
    );
  }

  static int _permute(int mask, List<int> inputs) {
    var result = 0;
    for (var row = 0; row < (1 << inputs.length); row++) {
      var original = 0;
      for (final (index, column) in inputs.indexed) {
        if (LogicCircuitPuzzle.input(row, column)) original |= 1 << index;
      }
      if ((mask & (1 << original)) != 0) result |= 1 << row;
    }
    return result;
  }
}

final class LogicGatesRun implements RoundRun {
  LogicGatesRun(this.deck);

  static const scoreVersion = 1;
  static const outputAction = '?';
  static const undoAction = 'u';
  static const cancelAction = 'c';
  static const gradeAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final LogicGatesDeck deck;
  final _gates = <GateConnection>[];
  var _round = 0;
  var _matches = 0;
  var _reviewing = false;
  LogicGateKind? _pendingGate;
  int? _first;
  int? _output;
  var _selectingOutput = false;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && rowMatches == puzzle.rowCount;
  @override
  int get points => (100 * _matches / (roundCount * puzzle.rowCount)).round();

  LogicCircuitPuzzle get puzzle => deck.puzzles[_round];
  List<GateConnection> get gates => List.unmodifiable(_gates);
  LogicGateKind? get pendingGate => _pendingGate;
  int? get first => _first;
  int? get output => _output;
  bool get selectingOutput => _selectingOutput;
  bool get selectingSignal => _pendingGate != null || _selectingOutput;
  int get signalCount => puzzle.tier.inputs + _gates.length;
  int get rowMatches => Iterable.generate(
    puzzle.rowCount,
  ).where((row) => outputAt(row) == puzzle.target(row)).length;
  int get totalMatches => _matches;

  bool? outputAt(int row) {
    final output = _output;
    if (output == null) return null;
    final signals = [
      for (var index = 0; index < puzzle.tier.inputs; index++)
        LogicCircuitPuzzle.input(row, index),
    ];
    for (final gate in _gates) {
      final second = gate.second;
      signals.add(
        gate.kind.evaluate(
          signals[gate.first],
          second != null && signals[second],
        ),
      );
    }
    return signals[output];
  }

  static String signalAction(int signal) => signal.toString();

  int? _signal(String action) {
    final signal = int.tryParse(action);
    return signal != null &&
            signal >= 0 &&
            signal < signalCount &&
            signalAction(signal) == action
        ? signal
        : null;
  }

  LogicGateKind? _gate(String action) =>
      puzzle.tier.palette.where((kind) => kind.action == action).firstOrNull;

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (selectingSignal) {
      return action == cancelAction || _signal(action) != null;
    }
    return switch (action) {
      gradeAction => _output != null,
      outputAction => _gates.isNotEmpty,
      undoAction => _gates.isNotEmpty,
      _ => _gates.length < puzzle.tier.budget && _gate(action) != null,
    };
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _gates.clear();
        _output = null;
        _reviewing = false;
      case gradeAction:
        _matches += rowMatches;
        _reviewing = true;
      case undoAction:
        _gates.removeLast();
        if (_output == signalCount) _output = null;
      case cancelAction:
        _pendingGate = null;
        _first = null;
        _selectingOutput = false;
      case outputAction:
        _selectingOutput = true;
      default:
        if (selectingSignal) {
          _connect(_signal(action)!);
        } else {
          _pendingGate = _gate(action);
        }
    }
    return true;
  }

  void _connect(int signal) {
    if (_selectingOutput) {
      _output = signal;
      _selectingOutput = false;
      return;
    }
    final kind = _pendingGate!;
    final first = _first;
    if (kind.arity == 2 && first == null) {
      _first = signal;
      return;
    }
    _gates.add((
      kind: kind,
      first: first ?? signal,
      second: first == null ? null : signal,
    ));
    _pendingGate = null;
    _first = null;
  }
}
