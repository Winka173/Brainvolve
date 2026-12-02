import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum RecallSymbol { sun, moon, leaf, drop, star, diamond }

enum ColorRecallTier {
  starter(4, 4, 3, 4, 1150, 280),
  standard(5, 5, 4, 6, 950, 240),
  advanced(6, 6, 5, 7, 750, 220);

  const ColorRecallTier(
    this.rounds,
    this.palette,
    this.shortest,
    this.longest,
    this.cueMs,
    this.gapMs,
  );

  final int rounds;
  final int palette;
  final int shortest;
  final int longest;
  final int cueMs;
  final int gapMs;
}

final class ColorRecallRound {
  const ColorRecallRound._(this.pad, this.cues);

  final List<RecallSymbol> pad;
  final List<RecallSymbol> cues;
}

final class ColorRecallDeck {
  ColorRecallDeck({required int seed, required ColorRecallTier tier})
    : cueDuration = Duration(milliseconds: tier.cueMs),
      gapDuration = Duration(milliseconds: tier.gapMs),
      rounds = _generate(seed, tier);

  const ColorRecallDeck.practice()
    : cueDuration = const Duration(milliseconds: 1450),
      gapDuration = const Duration(milliseconds: 350),
      rounds = const [
        ColorRecallRound._(
          [
            RecallSymbol.moon,
            RecallSymbol.sun,
            RecallSymbol.drop,
            RecallSymbol.leaf,
          ],
          [RecallSymbol.sun, RecallSymbol.moon, RecallSymbol.sun],
        ),
      ];

  static const gameId = 'MEM06';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final Duration cueDuration;
  final Duration gapDuration;
  final List<ColorRecallRound> rounds;

  static List<ColorRecallRound> _generate(int seed, ColorRecallTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _round(random, tier, repeat: round == 0),
    ]);
  }

  static ColorRecallRound _round(
    SeededRandom random,
    ColorRecallTier tier, {
    required bool repeat,
  }) {
    final symbols = [...RecallSymbol.values];
    random.shuffle(symbols);
    final pad = List<RecallSymbol>.unmodifiable(symbols.take(tier.palette));
    final length =
        tier.shortest + random.next(tier.longest - tier.shortest + 1);
    final cues = List.generate(length, (_) => pad[random.next(pad.length)]);
    if (repeat) cues[cues.length - 1] = cues.first;
    if (cues.every((symbol) => symbol == cues.first)) {
      final first = pad.indexOf(cues.first);
      cues[1] = pad[(first + 1) % pad.length];
    }
    return ColorRecallRound._(pad, List.unmodifiable(cues));
  }
}

enum ColorRecallPhase { show, recall, review }

final class ColorRecallRun implements RoundRun {
  ColorRecallRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const nextCue = '>';
  static const undoAction = 'u';
  static const submitAction = 's';

  final ColorRecallDeck deck;
  final _answer = <RecallSymbol>[];
  var _phase = ColorRecallPhase.show;
  var _round = 0;
  var _cue = 0;
  var _hits = 0;
  var _perfect = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.rounds.length;
  @override
  bool get reviewing => phase == ColorRecallPhase.review;
  @override
  bool get correct => reviewing && roundHits == puzzle.cues.length;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * hits / opportunities).round();

  int get cueIndex => _cue;
  int get hits => _hits;
  int get perfect => _perfect;
  ColorRecallPhase get phase => _phase;
  ColorRecallRound get puzzle => deck.rounds[round];
  RecallSymbol get currentCue => puzzle.cues[cueIndex];
  List<RecallSymbol> get answer => List.unmodifiable(_answer);
  int get opportunities =>
      deck.rounds.fold(0, (sum, round) => sum + round.cues.length);
  int get roundHits =>
      _answer.indexed.where((pair) => pair.$2 == puzzle.cues[pair.$1]).length;

  @override
  bool canApply(String action) {
    if (phase == ColorRecallPhase.show) return action == nextCue;
    if (reviewing) return action == advanceAction && !complete;
    if (action == undoAction) return _answer.isNotEmpty;
    if (action == submitAction) return _answer.length == puzzle.cues.length;
    final index = int.tryParse(action);
    return index != null &&
        index >= 0 &&
        index < puzzle.pad.length &&
        action == '$index' &&
        _answer.length < puzzle.cues.length;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case nextCue:
        if (_cue + 1 == puzzle.cues.length) {
          _phase = ColorRecallPhase.recall;
        } else {
          _cue++;
        }
      case advanceAction:
        _round++;
        _cue = 0;
        _answer.clear();
        _phase = ColorRecallPhase.show;
      case undoAction:
        _answer.removeLast();
      case submitAction:
        _phase = ColorRecallPhase.review;
        _hits += roundHits;
        if (correct) _perfect++;
      default:
        _answer.add(puzzle.pad[int.parse(action)]);
    }
    return true;
  }
}
