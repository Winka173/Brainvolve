import '../framework/seeded_random.dart';
import '../math/quick_choice.dart';

/// River Watch: things float down the river one at a time; say whether
/// each one has floated past before.
enum RiverWatchTier {
  starter(12, 6),
  standard(16, 9),
  advanced(20, 12);

  const RiverWatchTier(this.rounds, this.kinds);

  final int rounds;

  /// How many different things can appear.
  final int kinds;
}

final class RiverWatchDeck {
  RiverWatchDeck({required int seed, required this.tier})
    : questions = _generate(seed, tier);

  RiverWatchDeck.practice()
    : tier = RiverWatchTier.starter,
      questions = List.unmodifiable([
        _q(2, seen: false),
        _q(5, seen: false),
        _q(2, seen: true),
      ]);

  static const gameId = 'ATT16';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  /// Option order: new, seen before.
  static const newOption = 0, seenOption = 1;

  final RiverWatchTier tier;
  final List<QuickQuestion> questions;

  static QuickQuestion _q(int kind, {required bool seen}) => QuickQuestion(
    const ['new', 'seen'],
    seen ? seenOption : newOption,
    data: [kind],
  );

  static List<QuickQuestion> _generate(int seed, RiverWatchTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final shown = <int>{};
    return List.unmodifiable([
      for (var i = 0; i < tier.rounds; i++)
        () {
          // About two in five are repeats once something has gone past.
          final repeat =
              shown.isNotEmpty &&
              (shown.length == tier.kinds || random.next(5) < 2);
          final pool = repeat
              ? (shown.toList()..sort())
              : [
                  for (var k = 0; k < tier.kinds; k++)
                    if (!shown.contains(k)) k,
                ];
          final kind = pool[random.next(pool.length)];
          final seen = shown.contains(kind);
          shown.add(kind);
          return _q(kind, seen: seen);
        }(),
    ]);
  }
}

typedef RiverWatchRun = QuickChoiceRun;

const riverWatchScoreVersion = QuickChoiceRun.scoreVersion;
