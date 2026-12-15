import '../framework/seeded_random.dart';
import 'quick_choice.dart';

/// Make 24: four numbers; pick the one calculation (using each number
/// once) that makes the target. The others use the same numbers but miss.
enum MakeTargetTier {
  starter(5, 10),
  standard(6, 24),
  advanced(8, 24);

  const MakeTargetTier(this.rounds, this.target);

  final int rounds;
  final int target;
}

typedef _Expr = ({String text, double value});

final class MakeTargetDeck {
  MakeTargetDeck({required int seed, required this.tier})
    : questions = _generate(seed, tier);

  MakeTargetDeck.practice()
    : tier = MakeTargetTier.starter,
      questions = List.unmodifiable([_make(SeededRandom(5), 10)!]);

  static const gameId = 'MAT24';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final MakeTargetTier tier;
  final List<QuickQuestion> questions;

  static const _ops = ['+', '\u2212', '\u00d7', '\u00f7'];

  static double? _apply(double a, String op, double b) => switch (op) {
    '+' => a + b,
    '\u2212' => a - b,
    '\u00d7' => a * b,
    _ => b == 0 ? null : a / b,
  };

  /// Every calculation of [nums] in order with brackets of the forms
  /// ((a o b) o c) o d and (a o b) o (c o d).
  static List<_Expr> _all(List<int> n) {
    final out = <_Expr>[];
    for (final p in _ops) {
      for (final q in _ops) {
        for (final r in _ops) {
          final ab = _apply(n[0].toDouble(), p, n[1].toDouble());
          if (ab != null) {
            final abc = _apply(ab, q, n[2].toDouble());
            final all = abc == null ? null : _apply(abc, r, n[3].toDouble());
            if (all != null) {
              out.add((
                text: '((${n[0]} $p ${n[1]}) $q ${n[2]}) $r ${n[3]}',
                value: all,
              ));
            }
            final cd = _apply(n[2].toDouble(), r, n[3].toDouble());
            final split = cd == null ? null : _apply(ab, q, cd);
            if (split != null) {
              out.add((
                text: '(${n[0]} $p ${n[1]}) $q (${n[2]} $r ${n[3]})',
                value: split,
              ));
            }
          }
        }
      }
    }
    return out;
  }

  static QuickQuestion? _make(SeededRandom random, int target) {
    for (var attempt = 0; attempt < 200; attempt++) {
      final nums = [for (var i = 0; i < 4; i++) 1 + random.next(9)];
      final exprs = _all(nums);
      final hits = exprs.where((e) => (e.value - target).abs() < 1e-9).toList();
      final misses = exprs
          .where(
            (e) =>
                (e.value - target).abs() > 1e-9 &&
                e.value == e.value.roundToDouble(),
          )
          .toList();
      if (hits.isEmpty || misses.length < 3) continue;
      final right = hits[random.next(hits.length)];
      misses.sort((a, b) => a.text.compareTo(b.text));
      random.shuffle(misses);
      final wrong = <_Expr>[];
      for (final m in misses) {
        if (wrong.length == 3) break;
        if (wrong.every((w) => w.value != m.value)) wrong.add(m);
      }
      if (wrong.length < 3) continue;
      final options = [right, ...wrong];
      random.shuffle(options);
      return QuickQuestion(
        [for (final o in options) o.text],
        options.indexOf(right),
        data: [target, ...nums, for (final o in options) o.value.round()],
      );
    }
    return null;
  }

  static List<QuickQuestion> _generate(int seed, MakeTargetTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final out = <QuickQuestion>[];
    while (out.length < tier.rounds) {
      final q = _make(random, tier.target);
      if (q != null) out.add(q);
    }
    return List.unmodifiable(out);
  }
}

typedef MakeTargetRun = QuickChoiceRun;

const makeTargetScoreVersion = QuickChoiceRun.scoreVersion;
