import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'exact_fraction.dart';

enum PercentageChallengeTier {
  starter(8, 4),
  standard(10, 12),
  advanced(12, 20);

  const PercentageChallengeTier(this.rounds, this.spacing);
  final int rounds;
  final int spacing;
}

enum PercentageForm {
  portion,
  increase,
  decrease,
  rate,
  beforeIncrease,
  beforeDecrease,
}

final class PercentageQuestion {
  const PercentageQuestion(this.form, this.amount, this.known);

  final PercentageForm form;
  final int amount;
  final int known;

  bool get asksForRate => form == PercentageForm.rate;

  ExactFraction get value => switch (form) {
    PercentageForm.portion => ExactFraction(amount * known, 100),
    PercentageForm.increase => ExactFraction(amount * (100 + known), 100),
    PercentageForm.decrease => ExactFraction(amount * (100 - known), 100),
    PercentageForm.rate => ExactFraction(100 * known, amount),
    PercentageForm.beforeIncrease => ExactFraction(100 * amount, 100 + known),
    PercentageForm.beforeDecrease => ExactFraction(100 * amount, 100 - known),
  };

  int get roundedHundredths {
    final exact = value;
    final scaled = exact.numerator * BigInt.from(100);
    final units = scaled ~/ exact.denominator;
    final roundsUp =
        (scaled % exact.denominator) * BigInt.two >= exact.denominator;
    return units.toInt() + (roundsUp ? 1 : 0);
  }

  String get calculation => switch (form) {
    PercentageForm.portion => '$amount × $known ÷ 100',
    PercentageForm.increase => '$amount × (100 + $known) ÷ 100',
    PercentageForm.decrease => '$amount × (100 − $known) ÷ 100',
    PercentageForm.rate => '$known ÷ $amount × 100',
    PercentageForm.beforeIncrease => '$amount × 100 ÷ (100 + $known)',
    PercentageForm.beforeDecrease => '$amount × 100 ÷ (100 − $known)',
  };
}

final class PercentageChallengeDeck {
  PercentageChallengeDeck({
    required int seed,
    required PercentageChallengeTier tier,
  }) : questions = _generate(seed, tier);

  const PercentageChallengeDeck.practice()
    : questions = const [
        PercentageQuestion(PercentageForm.portion, 90, 20),
        PercentageQuestion(PercentageForm.rate, 32, 1),
        PercentageQuestion(PercentageForm.beforeDecrease, 72, 20),
      ];

  static const gameId = 'MAT10';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<PercentageQuestion> questions;

  static List<PercentageQuestion> _generate(
    int seed,
    PercentageChallengeTier tier,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final forms = switch (tier) {
      PercentageChallengeTier.starter => const [PercentageForm.portion],
      PercentageChallengeTier.standard =>
        PercentageForm.values.take(4).toList(),
      PercentageChallengeTier.advanced => PercentageForm.values,
    };
    final schedule = [
      for (var i = 0; i < tier.rounds; i++) forms[i % forms.length],
    ];
    random.shuffle(schedule);
    var boundaryIncluded = false;
    final questions = <PercentageQuestion>[];
    for (final (index, form) in schedule.indexed) {
      if (tier == PercentageChallengeTier.advanced &&
          form == PercentageForm.rate &&
          !boundaryIncluded) {
        questions.add(PercentageQuestion(form, 32, 1 + 2 * random.next(4)));
        boundaryIncluded = true;
      } else {
        questions.add(_question(random, tier, index, form));
      }
    }
    return List.unmodifiable(questions);
  }

  static PercentageQuestion _question(
    SeededRandom random,
    PercentageChallengeTier tier,
    int index,
    PercentageForm form,
  ) {
    const introductory = [5, 10, 15, 20, 25, 40, 50, 75];
    final amount = 37 + index * tier.spacing + random.next(tier.spacing);
    final known = switch (form) {
      PercentageForm.rate => 1 + random.next(amount - 1),
      _ when tier == PercentageChallengeTier.starter =>
        introductory[random.next(introductory.length)],
      _ => 5 + random.next(71),
    };
    return PercentageQuestion(form, amount, known);
  }
}

final class PercentageChallengeRun implements RoundRun {
  PercentageChallengeRun(this.deck);

  static const scoreVersion = 1;
  static const decimalAction = '.';
  static const eraseAction = 'x';
  static const checkAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final PercentageChallengeDeck deck;
  var _round = 0;
  var _draft = '';
  var _reviewing = false;
  var _hits = 0;

  PercentageQuestion get question => deck.questions[round];
  String get draft => _draft;
  int get hits => _hits;
  int? get submittedHundredths {
    if (draft.isEmpty || draft.endsWith('.')) return null;
    final pieces = draft.split('.');
    final fractional = pieces.length == 1
        ? 0
        : int.parse(pieces[1].padRight(2, '0'));
    return int.parse(pieces.first) * 100 + fractional;
  }

  static String format(int hundredths, String separator) {
    final part = hundredths % 100;
    return part == 0
        ? '${hundredths ~/ 100}'
        : '${hundredths ~/ 100}$separator${part.toString().padLeft(2, '0')}';
  }

  @override
  int get round => _round;
  @override
  int get roundCount => deck.questions.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct =>
      reviewing && submittedHundredths == question.roundedHundredths;
  @override
  int get points => (100 * hits / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    final point = draft.indexOf('.');
    return switch (action) {
      decimalAction => point < 0,
      eraseAction => draft.isNotEmpty,
      checkAction => submittedHundredths != null,
      _ =>
        action.length == 1 &&
            action.codeUnitAt(0) >= 48 &&
            action.codeUnitAt(0) <= 57 &&
            (point < 0
                ? draft.length < 4 && draft != '0'
                : draft.length - point <= 2),
    };
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _draft = '';
        _reviewing = false;
      case checkAction:
        _reviewing = true;
        if (correct) _hits++;
      case decimalAction:
        _draft = draft.isEmpty ? '0.' : '$draft.';
      case eraseAction:
        _draft = draft.substring(0, draft.length - 1);
      default:
        _draft += action;
    }
    return true;
  }
}
