import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum MatchSymbol { star, leaf, diamond, bolt, moon, ring, flag, flower }

enum QuickMatchTier {
  starter(8, 4, 5),
  standard(12, 5, 7),
  advanced(16, 6, 8);

  const QuickMatchTier(this.rounds, this.options, this.symbols);

  final int rounds;
  final int options;
  final int symbols;
}

typedef SymbolPair = (MatchSymbol, MatchSymbol);

final class QuickMatchPuzzle {
  const QuickMatchPuzzle._(this.cue, this.options, this.answerIndex);

  static const practice = QuickMatchPuzzle._(
    (MatchSymbol.star, MatchSymbol.leaf),
    [
      (MatchSymbol.moon, MatchSymbol.leaf),
      (MatchSymbol.leaf, MatchSymbol.star),
      (MatchSymbol.star, MatchSymbol.bolt),
    ],
    1,
  );

  final SymbolPair cue;
  final List<SymbolPair> options;
  final int answerIndex;

  static bool equivalent(SymbolPair a, SymbolPair b) =>
      a == b || a.$1 == b.$2 && a.$2 == b.$1;

  static QuickMatchPuzzle _generate(SeededRandom random, QuickMatchTier tier) {
    final collection = MatchSymbol.values.take(tier.symbols).toList();
    random.shuffle(collection);
    final cue = (collection[0], collection[1]);
    final other = collection.skip(2);
    final near = [
      for (final mark in other) ...[(cue.$1, mark), (cue.$2, mark)],
    ];
    random.shuffle(near);
    final pairs = [(cue.$2, cue.$1), ...near.take(tier.options - 1)];
    random.shuffle(pairs);
    return QuickMatchPuzzle._(
      cue,
      List.unmodifiable(pairs),
      pairs.indexWhere((choice) => equivalent(cue, choice)),
    );
  }
}

final class QuickMatchDeck {
  QuickMatchDeck({required int seed, required QuickMatchTier tier})
    : puzzles = _generate(seed, tier);

  const QuickMatchDeck.practice() : puzzles = const [QuickMatchPuzzle.practice];

  static const gameId = 'SPD02';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<QuickMatchPuzzle> puzzles;

  static List<QuickMatchPuzzle> _generate(int seed, QuickMatchTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable(
      List.generate(
        tier.rounds,
        (_) => QuickMatchPuzzle._generate(random, tier),
      ),
    );
  }
}

final class QuickMatchRun implements RoundRun {
  QuickMatchRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const maxLatencyMs = 60000;
  static final _choice = RegExp(r'^([0-5])(?:@([1-9]\d{0,4}))?$');

  final QuickMatchDeck deck;
  final _samples = <int>[];
  int _round = 0;
  int _hits = 0;
  int? _selection;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  QuickMatchPuzzle get puzzle => deck.puzzles[_round];
  int? get selection => _selection;
  int get hits => _hits;
  List<int> get samples => List.unmodifiable(_samples);
  int? get medianMs {
    if (_samples.isEmpty) return null;
    final sorted = [..._samples]..sort();
    final mid = sorted.length ~/ 2;
    return (sorted[mid] + sorted[(sorted.length - 1) ~/ 2]) ~/ 2;
  }

  @override
  bool get reviewing => _selection != null;
  @override
  bool get correct => _selection == puzzle.answerIndex;
  @override
  bool get complete => reviewing && _round == roundCount - 1;
  @override
  int get points => (100 * hits / roundCount).round();

  static String withLatency(String action, int? latency) =>
      latency != null && latency > 0 && latency <= maxLatencyMs
      ? '$action@$latency'
      : action;

  @override
  bool canApply(String action) {
    if (action == advanceAction) return reviewing && !complete;
    final match = _choice.firstMatch(action);
    if (reviewing || match == null) return false;
    final value = int.parse(match[1]!);
    final latency = int.tryParse(match[2] ?? '');
    return value < puzzle.options.length &&
        (latency == null || latency <= maxLatencyMs);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    if (action == advanceAction) {
      _round++;
      _selection = null;
      return true;
    }
    final match = _choice.firstMatch(action)!;
    _selection = int.parse(match[1]!);
    if (correct) {
      _hits++;
      final latency = int.tryParse(match[2] ?? '');
      if (latency != null) _samples.add(latency);
    }
    return true;
  }
}
