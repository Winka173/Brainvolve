import '../framework/cue_recall_run.dart';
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

typedef ColorRecallRound = CueRecallRound<RecallSymbol>;

final class ColorRecallDeck {
  ColorRecallDeck({required int seed, required ColorRecallTier tier})
    : cueDuration = Duration(milliseconds: tier.cueMs),
      gapDuration = Duration(milliseconds: tier.gapMs),
      rounds = _generate(seed, tier);

  const ColorRecallDeck.practice()
    : cueDuration = const Duration(milliseconds: 1450),
      gapDuration = const Duration(milliseconds: 350),
      rounds = const [
        ColorRecallRound(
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
    return ColorRecallRound(pad, List.unmodifiable(cues));
  }
}

typedef ColorRecallPhase = CueRecallPhase;

final class ColorRecallRun extends CueRecallRun<RecallSymbol> {
  ColorRecallRun(this.deck) : super(deck.rounds);

  static const scoreVersion = 1;
  static const advanceAction = CueRecallRun.advanceAction;
  static const nextCue = CueRecallRun.nextCue;
  static const undoAction = CueRecallRun.undoAction;
  static const submitAction = CueRecallRun.submitAction;

  final ColorRecallDeck deck;
}
