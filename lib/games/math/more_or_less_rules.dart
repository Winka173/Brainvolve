import '../framework/seeded_random.dart';
import 'quick_choice.dart';

/// More or Less: two calculations side by side; pick the larger, or
/// "equal" when they match.
enum MoreOrLessTier {
  starter(8),
  standard(10),
  advanced(12);

  const MoreOrLessTier(this.rounds);

  final int rounds;
}

/// A calculation: text for display and its value.
typedef Calculation = ({String text, int value});

final class MoreOrLessDeck {
  MoreOrLessDeck({required int seed, required this.tier})
    : questions = _generate(seed, tier);

  MoreOrLessDeck.practice()
    : tier = MoreOrLessTier.starter,
      questions = List.unmodifiable([
        _question((text: '7 + 5', value: 12), (text: '3 + 4', value: 7)),
      ]);

  static const gameId = 'MAT23';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  /// Option order: left larger, equal, right larger.
  static const left = 0, equal = 1, right = 2;

  final MoreOrLessTier tier;
  final List<QuickQuestion> questions;

  static QuickQuestion _question(Calculation a, Calculation b) => QuickQuestion(
    [a.text, '=', b.text],
    a.value > b.value
        ? left
        : a.value == b.value
        ? equal
        : right,
    data: [a.value, b.value],
  );

  static Calculation _calc(SeededRandom random, MoreOrLessTier tier) {
    int pick(int lo, int hi) => lo + random.next(hi - lo + 1);
    switch (tier) {
      case MoreOrLessTier.starter:
        final a = pick(2, 20), b = pick(2, 20);
        return random.next(2) == 0
            ? (text: '$a + $b', value: a + b)
            : (text: '${a + b} \u2212 $b', value: a);
      case MoreOrLessTier.standard:
        final a = pick(2, 12), b = pick(2, 12);
        return random.next(2) == 0
            ? (text: '$a \u00d7 $b', value: a * b)
            : (text: '${a * b} \u00f7 $b', value: a);
      case MoreOrLessTier.advanced:
        final a = pick(2, 12), b = pick(2, 9), c = pick(2, 30);
        return random.next(2) == 0
            ? (text: '$a \u00d7 $b + $c', value: a * b + c)
            : (text: '$a \u00d7 $b \u2212 $c', value: a * b - c);
    }
  }

  static List<QuickQuestion> _generate(int seed, MoreOrLessTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final out = <QuickQuestion>[];
    while (out.length < tier.rounds) {
      final a = _calc(random, tier);
      var b = _calc(random, tier);
      // Keep the values close so it takes real working out; about one in
      // six rounds is a tie.
      if (random.next(6) == 0) {
        for (var i = 0; i < 40 && b.value != a.value; i++) {
          b = _calc(random, tier);
        }
      }
      if (a.text == b.text) continue;
      final gap = (a.value - b.value).abs();
      if (gap > (a.value.abs() * .35).ceil() + 2) continue;
      out.add(_question(a, b));
    }
    return List.unmodifiable(out);
  }
}

typedef MoreOrLessRun = QuickChoiceRun;

const moreOrLessScoreVersion = QuickChoiceRun.scoreVersion;
