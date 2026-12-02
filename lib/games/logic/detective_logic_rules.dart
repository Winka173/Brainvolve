import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'detective_logic_content.dart';

enum DetectiveLogicTier {
  starter(3, 3),
  standard(3, 4),
  advanced(3, 5);

  const DetectiveLogicTier(this.rounds, this.suspects);

  final int rounds;
  final int suspects;
}

final class DetectivePuzzle {
  DetectivePuzzle(
    this.file,
    Iterable<int> suspectOrder,
    Iterable<int> clueOrder,
  ) : suspects = List.unmodifiable(suspectOrder),
      clues = List.unmodifiable(clueOrder);

  final DetectiveCase file;
  final List<int> suspects;
  final List<int> clues;

  String person(int suspect) => file.suspects[suspects[suspect]];
  CaseEvidence evidence(int clue) => file.evidence[clues[clue]];

  bool fits(int suspect, int clue) =>
      evidence(clue).matches(file.ledger, suspects[suspect]);

  List<int> candidates(Iterable<int> evidence) => [
    for (var index = 0; index < suspects.length; index++)
      if (evidence.every((clue) => fits(index, clue))) index,
  ];

  late final solution = candidates(Iterable.generate(clues.length)).single;

  late final minimumProof = _findMinimumProof();

  List<int> _findMinimumProof() {
    List<int>? best;
    for (var chosen = 1; chosen < 1 << clues.length; chosen++) {
      final examined = [
        for (var index = 0; index < clues.length; index++)
          if (chosen & (1 << index) != 0) index,
      ];
      if ((best == null || examined.length < best.length) &&
          candidates(examined).length == 1) {
        best = examined;
      }
    }
    return List.unmodifiable(best!);
  }
}

final class DetectiveLogicDeck {
  DetectiveLogicDeck({required int seed, required DetectiveLogicTier tier})
    : puzzles = _generate(seed, tier);

  DetectiveLogicDeck.practice()
    : puzzles = List.unmodifiable([
        DetectivePuzzle(detectiveCases.first, [0, 1, 2], [0, 1, 2]),
      ]);

  static const gameId = 'LOG20';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<DetectivePuzzle> puzzles;

  static List<DetectivePuzzle> _generate(int seed, DetectiveLogicTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final files = detectiveCases
        .where((file) => file.suspects.length == tier.suspects)
        .toList();
    random.shuffle(files);
    return List.unmodifiable(
      files.take(tier.rounds).map((file) {
        final suspects = List.generate(file.suspects.length, (index) => index);
        final clues = List.generate(file.evidence.length, (index) => index);
        random.shuffle(suspects);
        random.shuffle(clues);
        return DetectivePuzzle(file, suspects, clues);
      }),
    );
  }
}

final class DetectiveLogicRun implements RoundRun {
  DetectiveLogicRun(this.deck);

  static const scoreVersion = 1;
  static const gradeAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final DetectiveLogicDeck deck;
  final _proof = <int>{};
  int? _suspect;
  var _round = 0;
  var _total = 0;
  var _correct = 0;
  var _reviewing = false;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && roundPoints == 100;
  @override
  int get points => (_total / roundCount).round();

  DetectivePuzzle get puzzle => deck.puzzles[round];
  int? get suspect => _suspect;
  int get correctSuspects => _correct;
  Set<int> get proof => Set.unmodifiable(_proof);
  bool get supported => puzzle.candidates(_proof).length == 1;
  int get roundPoints {
    if (_suspect != puzzle.solution) return 0;
    if (!supported) return 50;
    return 50 + (50 * puzzle.minimumProof.length / _proof.length).round();
  }

  static String choose(int person) => person.toRadixString(36);
  static String cite(int clue) => (10 + clue).toRadixString(36);

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == gradeAction) return _suspect != null && _proof.isNotEmpty;
    final index = int.tryParse(action, radix: 36);
    if (index == null || index < 0 || index.toRadixString(36) != action) {
      return false;
    }
    return index < puzzle.suspects.length ||
        (index >= 10 && index < 10 + puzzle.clues.length);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _suspect = null;
        _proof.clear();
        _reviewing = false;
      case gradeAction:
        _total += roundPoints;
        if (_suspect == puzzle.solution) _correct++;
        _reviewing = true;
      default:
        final index = int.parse(action, radix: 36);
        if (index < 10) {
          _suspect = index;
        } else {
          final clue = index - 10;
          if (!_proof.remove(clue)) _proof.add(clue);
        }
    }
    return true;
  }
}
