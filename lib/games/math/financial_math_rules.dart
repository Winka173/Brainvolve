import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'exact_fraction.dart';

enum FinancialMathTier {
  starter(6, 2, 9999),
  standard(8, 3, 79999),
  advanced(10, 4, 399999);

  const FinancialMathTier(this.rounds, this.forms, this.ceiling);
  final int rounds;
  final int forms;
  final int ceiling;
}

enum FinancialMathForm { discount, budget, interest, checkout }

sealed class FinancialQuestion {
  const FinancialQuestion();
  ExactFraction get exactCents;

  int get cents {
    final exact = exactCents;
    final unit = exact.numerator ~/ exact.denominator;
    final remainder = exact.numerator % exact.denominator;
    return unit.toInt() + (remainder * BigInt.two >= exact.denominator ? 1 : 0);
  }
}

final class DiscountQuestion extends FinancialQuestion {
  const DiscountQuestion(this.price, this.percent);
  final int price;
  final int percent;

  @override
  ExactFraction get exactCents => ExactFraction(price * (100 - percent), 100);
}

final class BudgetQuestion extends FinancialQuestion {
  BudgetQuestion(this.budget, Iterable<int> expenses)
    : expenses = List.unmodifiable(expenses);
  final int budget;
  final List<int> expenses;

  @override
  ExactFraction get exactCents =>
      ExactFraction(budget - expenses.fold(0, (sum, expense) => sum + expense));
}

final class InterestQuestion extends FinancialQuestion {
  const InterestQuestion(this.principal, this.annualPercent, this.months);
  final int principal;
  final int annualPercent;
  final int months;

  @override
  ExactFraction get exactCents =>
      ExactFraction(principal * annualPercent * months, 1200);
}

final class CheckoutQuestion extends FinancialQuestion {
  const CheckoutQuestion(this.price, this.discount, this.fee);
  final int price;
  final int discount;
  final int fee;

  @override
  ExactFraction get exactCents =>
      ExactFraction(price * (100 - discount) + 100 * fee, 100);
}

final class FinancialMathDeck {
  FinancialMathDeck({required int seed, required FinancialMathTier tier})
    : questions = _generate(seed, tier);

  FinancialMathDeck.practice()
    : questions = List.unmodifiable([
        const DiscountQuestion(1999, 50),
        BudgetQuestion(8500, const [1450, 2230, 1120]),
        const InterestQuestion(10000, 6, 3),
        const CheckoutQuestion(3995, 25, 300),
      ]);

  static const gameId = 'MAT20';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<FinancialQuestion> questions;

  static List<FinancialQuestion> _generate(int seed, FinancialMathTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final forms = [
      for (var round = 0; round < tier.rounds; round++)
        FinancialMathForm.values[round % tier.forms],
    ];
    random.shuffle(forms);
    var midpoint = tier == FinancialMathTier.advanced;
    final questions = <FinancialQuestion>[];
    for (final form in forms) {
      if (midpoint && form == FinancialMathForm.discount) {
        // Odd cents at 50% make the half-cent rounding decision observable.
        questions.add(DiscountQuestion(1999 + 200 * random.next(20), 50));
        midpoint = false;
      } else {
        questions.add(_question(random, tier, form));
      }
    }
    return List.unmodifiable(questions);
  }

  static FinancialQuestion _question(
    SeededRandom random,
    FinancialMathTier tier,
    FinancialMathForm form,
  ) {
    final base = 1500 + random.next(tier.ceiling - 1499);
    final percent = 5 + random.next(56);
    return switch (form) {
      FinancialMathForm.discount => DiscountQuestion(base, percent),
      FinancialMathForm.budget => BudgetQuestion(base, [
        base ~/ 6 + random.next(base ~/ 8),
        base ~/ 9 + random.next(base ~/ 8),
        if (tier != FinancialMathTier.starter)
          base ~/ 11 + random.next(base ~/ 9),
      ]),
      FinancialMathForm.interest => InterestQuestion(
        base,
        2 + random.next(11),
        2 + random.next(17),
      ),
      FinancialMathForm.checkout => CheckoutQuestion(
        base,
        percent,
        125 + random.next(1180),
      ),
    };
  }
}

final class FinancialMathRun implements RoundRun {
  FinancialMathRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const decimalAction = '.';
  static const eraseAction = '!';

  final FinancialMathDeck deck;
  var _round = 0;
  var _draft = '';
  var _hits = 0;
  var _reviewing = false;

  FinancialQuestion get question => deck.questions[round];
  String get draft => _draft;
  int get hits => _hits;

  int? get enteredCents {
    if (draft.isEmpty || draft.endsWith('.')) return null;
    final pieces = draft.split('.');
    final cents = pieces.length == 1
        ? 0
        : int.parse(pieces[1].padRight(2, '0'));
    return 100 * int.parse(pieces.first) + cents;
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
  bool get correct => reviewing && enteredCents == question.cents;
  @override
  int get points => (100 * hits / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    final decimal = draft.indexOf('.');
    return switch (action) {
      decimalAction => decimal < 0,
      eraseAction => draft.isNotEmpty,
      checkAction => enteredCents != null,
      _ =>
        action.length == 1 &&
            int.tryParse(action) != null &&
            (decimal < 0
                ? draft.length < 5 && draft != '0'
                : draft.length - decimal <= 2),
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
