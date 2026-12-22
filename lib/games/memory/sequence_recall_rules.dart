import '../framework/seeded_random.dart';

enum SequenceTier {
  starter(alphabet: 4, rounds: 5, initialLength: 3, maxLength: 5),
  standard(alphabet: 6, rounds: 6, initialLength: 4, maxLength: 6),
  advanced(alphabet: 8, rounds: 7, initialLength: 5, maxLength: 8);

  const SequenceTier({
    required this.alphabet,
    required this.rounds,
    required this.initialLength,
    required this.maxLength,
  });

  final int alphabet;
  final int rounds;
  final int initialLength;
  final int maxLength;

  int lengthAt(int round) =>
      (initialLength + round ~/ 2).clamp(initialLength, maxLength);
}

final class SequenceDeck {
  SequenceDeck({required int seed, required SequenceTier tier})
    : alphabet = tier.alphabet,
      sequences = _generate(seed, tier);

  const SequenceDeck.practice()
    : alphabet = 4,
      sequences = const [
        [2, 4, 2],
      ];

  static const gameId = 'MEM02';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final int alphabet;
  final List<List<int>> sequences;

  static List<List<int>> _generate(int seed, SequenceTier tier) {
    if (seed < 1 || seed > maxSeed) {
      throw ArgumentError.value(seed, 'seed');
    }
    final random = SeededRandom(seed);
    final sequences = <List<int>>[];
    for (var round = 0; round < tier.rounds; round++) {
      var cues = List.generate(
        tier.lengthAt(round),
        (_) => random.next(tier.alphabet) + 1,
      );
      if (cues.every((cue) => cue == cues.first)) {
        cues[cues.length - 1] = cues.first % tier.alphabet + 1;
      }
      if (sequences.isNotEmpty &&
          cues.length == sequences.last.length &&
          cues.indexed.every((entry) => sequences.last[entry.$1] == entry.$2)) {
        cues = [for (final cue in cues) cue % tier.alphabet + 1];
      }
      sequences.add(List.unmodifiable(cues));
    }
    return List.unmodifiable(sequences);
  }
}

enum SequencePhase { observe, recall, review, complete }

final class SequenceRun {
  SequenceRun(this.deck);

  static const scoreVersion = 1;
  static const nextCue = '>';
  static const undo = '<';
  static const submit = '!';
  static const nextRound = 'n';

  final SequenceDeck deck;
  final _answer = <int>[];
  SequencePhase _phase = SequencePhase.observe;
  int _round = 0;
  int _cue = 0;
  int _lastCorrect = 0;
  int _totalCorrect = 0;
  int _perfectRounds = 0;
  final _marks = <bool>[];

  SequencePhase get phase => _phase;
  int get round => _round;
  int get cueIndex => _cue;
  int get currentCue => sequence[_cue];
  int get lastCorrect => _lastCorrect;
  int get perfectRounds => _perfectRounds;

  /// Whether each answered round was fully right, oldest first.
  List<bool> get marks => List.unmodifiable(_marks);
  int get opportunities =>
      deck.sequences.fold(0, (sum, cues) => sum + cues.length);
  int get points => (100 * _totalCorrect / opportunities).round();
  List<int> get sequence => deck.sequences[_round];
  List<int> get answer => List.unmodifiable(_answer);

  bool apply(String action) {
    switch (_phase) {
      case SequencePhase.observe:
        if (action != nextCue) return false;
        if (_cue == sequence.length - 1) {
          _phase = SequencePhase.recall;
        } else {
          _cue++;
        }
        return true;
      case SequencePhase.recall:
        return _recall(action);
      case SequencePhase.review:
        if (action != nextRound) return false;
        _round++;
        _cue = 0;
        _answer.clear();
        _phase = SequencePhase.observe;
        return true;
      case SequencePhase.complete:
        return false;
    }
  }

  bool _recall(String action) {
    switch (action) {
      case undo:
        if (_answer.isEmpty) return false;
        _answer.removeLast();
        return true;
      case submit:
        if (_answer.length != sequence.length) return false;
        _lastCorrect = sequence.indexed
            .where((entry) => _answer[entry.$1] == entry.$2)
            .length;
        _totalCorrect += _lastCorrect;
        if (_lastCorrect == sequence.length) _perfectRounds++;
        _marks.add(_lastCorrect == sequence.length);
        _phase = _round == deck.sequences.length - 1
            ? SequencePhase.complete
            : SequencePhase.review;
        return true;
      default:
        final cue = int.tryParse(action);
        if (action.length != 1 ||
            cue == null ||
            cue < 1 ||
            cue > deck.alphabet ||
            _answer.length == sequence.length) {
          return false;
        }
        _answer.add(cue);
        return true;
    }
  }
}
