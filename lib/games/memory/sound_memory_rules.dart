import '../framework/cue_recall_run.dart';
import '../framework/seeded_random.dart';

enum SoundMemoryMode { visual, audio }

enum ToneVoice { soft, bell, reed }

enum TonePitch { low, lowerMiddle, middle, upperMiddle, high }

String soundMemoryClip(ToneVoice timbre, TonePitch pitch) =>
    'memory_${timbre.name}_${pitch.index + 1}';

enum SoundMemoryTier {
  starter(4, 3, 3, 4, 1150, ToneVoice.soft),
  standard(5, 4, 4, 6, 930, ToneVoice.bell),
  advanced(6, 5, 5, 7, 770, null);

  const SoundMemoryTier(
    this.rounds,
    this.pitchCount,
    this.shortest,
    this.longest,
    this.intervalMs,
    this.skillTimbre,
  );

  final int rounds;
  final int pitchCount;
  final int shortest;
  final int longest;
  final int intervalMs;
  final ToneVoice? skillTimbre;
}

final class SoundMemoryDeck {
  SoundMemoryDeck({required int seed, required this.tier, required this.mode})
    : cueInterval = Duration(milliseconds: tier.intervalMs),
      rounds = _generate(seed, tier);

  const SoundMemoryDeck.practice(this.mode)
    : tier = SoundMemoryTier.starter,
      cueInterval = const Duration(milliseconds: 1350),
      rounds = const [
        CueRecallRound(
          [TonePitch.low, TonePitch.middle, TonePitch.high],
          [TonePitch.low, TonePitch.high, TonePitch.low],
        ),
      ];

  static const gameId = 'MEM08';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final SoundMemoryTier tier;
  final SoundMemoryMode mode;
  final Duration cueInterval;
  final List<CueRecallRound<TonePitch>> rounds;

  ToneVoice timbreAt(int round, int cue) =>
      tier.skillTimbre ??
      ToneVoice.values[(round + cue) % ToneVoice.values.length];

  static List<CueRecallRound<TonePitch>> _generate(
    int seed,
    SoundMemoryTier tier,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final pad = switch (tier) {
      SoundMemoryTier.starter => const [
        TonePitch.low,
        TonePitch.middle,
        TonePitch.high,
      ],
      SoundMemoryTier.standard => const [
        TonePitch.low,
        TonePitch.lowerMiddle,
        TonePitch.middle,
        TonePitch.high,
      ],
      SoundMemoryTier.advanced => TonePitch.values,
    };
    return List.unmodifiable([
      for (var index = 0; index < tier.rounds; index++)
        CueRecallRound(pad, _pitches(random, tier, pad)),
    ]);
  }

  static List<TonePitch> _pitches(
    SeededRandom random,
    SoundMemoryTier tier,
    List<TonePitch> pad,
  ) {
    final length =
        tier.shortest + random.next(tier.longest - tier.shortest + 1);
    final sequence = List.generate(length, (_) => pad[random.next(pad.length)]);
    if (sequence.every((pitch) => pitch == sequence.first)) {
      sequence[1] = pad[(pad.indexOf(sequence.first) + 1) % pad.length];
    }
    return List.unmodifiable(sequence);
  }
}

final class SoundMemoryRun extends CueRecallRun<TonePitch> {
  SoundMemoryRun(this.deck) : super(deck.rounds);

  static const scoreVersion = 1;
  final SoundMemoryDeck deck;
}
