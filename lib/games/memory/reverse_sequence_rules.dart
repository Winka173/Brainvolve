import '../framework/cue_recall_run.dart';
import '../framework/seeded_random.dart';

enum ReverseSequenceTier {
  starter(4, 5, 3, 4, 1200, 275),
  standard(5, 6, 4, 6, 1000, 230),
  advanced(6, 8, 5, 8, 790, 205);

  const ReverseSequenceTier(
    this.rounds,
    this.pad,
    this.shortest,
    this.longest,
    this.exposureMs,
    this.gapMs,
  );

  final int rounds;
  final int pad;
  final int shortest;
  final int longest;
  final int exposureMs;
  final int gapMs;
}

final class ReverseSequenceDeck {
  ReverseSequenceDeck({required int seed, required ReverseSequenceTier tier})
    : exposureMs = tier.exposureMs,
      gapMs = tier.gapMs,
      rounds = _generate(seed, tier);

  const ReverseSequenceDeck.practice()
    : exposureMs = 1500,
      gapMs = 300,
      rounds = const [
        CueRecallRound([1, 2, 3, 4, 5], [2, 4, 2, 5]),
      ];

  static const gameId = 'MEM12';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final int exposureMs;
  final int gapMs;
  final List<CueRecallRound<int>> rounds;

  static List<CueRecallRound<int>> _generate(
    int seed,
    ReverseSequenceTier tier,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final pad = List<int>.unmodifiable(
      List.generate(tier.pad, (index) => index + 1),
    );
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _round(random, tier, pad),
    ]);
  }

  static CueRecallRound<int> _round(
    SeededRandom random,
    ReverseSequenceTier tier,
    List<int> pad,
  ) {
    final count = tier.shortest + random.next(tier.longest - tier.shortest + 1);
    final cues = List.generate(count, (_) => pad[random.next(pad.length)]);
    if (cues.first == cues.last) {
      cues[cues.length - 1] = pad[cues.first % pad.length];
    }
    return CueRecallRound(pad, List.unmodifiable(cues));
  }
}

final class ReverseSequenceRun extends CueRecallRun<int> {
  ReverseSequenceRun(this.deck) : super(deck.rounds);

  static const scoreVersion = 1;
  final ReverseSequenceDeck deck;

  @override
  List<int> get expectedOrder => puzzle.cues.reversed.toList(growable: false);
}
