import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum MultiplicationTier {
  starter(rounds: 8, maximumFactor: 9),
  standard(rounds: 12, maximumFactor: 18),
  advanced(rounds: 16, maximumFactor: 35);

  const MultiplicationTier({required this.rounds, required this.maximumFactor});

  final int rounds;
  final int maximumFactor;
}

final class MultiplicationQuestion {
  const MultiplicationQuestion(this.left, this.right);

  final int left;
  final int right;
  int get answer => left * right;
}

final class MultiplicationDeck {
  MultiplicationDeck({required int seed, required MultiplicationTier tier})
    : questions = _generate(seed, tier);

  const MultiplicationDeck.practice()
    : questions = const [MultiplicationQuestion(6, 7)];

  static const gameId = 'MAT03';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<MultiplicationQuestion> questions;

  static List<MultiplicationQuestion> _generate(
    int seed,
    MultiplicationTier tier,
  ) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final largest = tier.maximumFactor;
    final split = (largest + 2) ~/ 2;
    final warmup = <(int, int)>[];
    final challenge = <(int, int)>[];
    for (var larger = 4; larger <= largest; larger++) {
      for (var smaller = 2; smaller <= larger; smaller++) {
        final pool = larger <= split ? warmup : challenge;
        pool.add((smaller, larger));
      }
    }
    random.shuffle(warmup);
    random.shuffle(challenge);
    final questions = [
      ...warmup.take(tier.rounds ~/ 4),
      ...challenge.take(tier.rounds - tier.rounds ~/ 4),
    ];
    return List.unmodifiable([
      for (final (a, b) in questions)
        if (random.next(2) == 0)
          MultiplicationQuestion(a, b)
        else
          MultiplicationQuestion(b, a),
    ]);
  }
}

final class MultiplicationRun implements RoundRun {
  MultiplicationRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const skipAction = 's';
  static final _digits = RegExp(r'^\d{1,4}$');

  final MultiplicationDeck deck;
  int _round = 0;
  int? _response;
  bool _skipped = false;
  int _hits = 0;
  int _skips = 0;
  int _streak = 0;
  int _best = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.questions.length;
  MultiplicationQuestion get question => deck.questions[_round];
  int? get response => _response;
  int get hits => _hits;
  int get skipped => _skips;
  int get misses => _round + (reviewing ? 1 : 0) - _hits - _skips;
  int get streak => _streak;
  int get bestStreak => _best;

  @override
  bool get correct => _response == question.answer;
  @override
  bool get reviewing => _response != null || _skipped;
  @override
  bool get complete => reviewing && _round == roundCount - 1;
  @override
  int get points => (100 * _hits / roundCount).round();

  static String? answerAction(String raw) {
    final digits = raw.trim();
    return _digits.hasMatch(digits) ? '=${int.parse(digits)}' : null;
  }

  @override
  bool canApply(String action) {
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing) return false;
    if (action == skipAction) return true;
    return action.startsWith('=') &&
        answerAction(action.substring(1)) == action;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    if (action == advanceAction) {
      _round++;
      _response = null;
      _skipped = false;
      return true;
    }
    _skipped = action == skipAction;
    if (_skipped) {
      _skips++;
    } else {
      _response = int.parse(action.substring(1));
    }
    if (correct) {
      _hits++;
      _streak++;
      if (_streak > _best) _best = _streak;
    } else {
      _streak = 0;
    }
    return true;
  }
}
