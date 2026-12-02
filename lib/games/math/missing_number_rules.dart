import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum MissingNumberTier {
  starter(8, 20, false),
  standard(10, 50, false),
  advanced(12, 90, true);

  const MissingNumberTier(this.rounds, this.maximum, this.signed);

  final int rounds;
  final int maximum;
  final bool signed;
}

enum MissingForm {
  firstAdd,
  secondAdd,
  firstSubtract,
  secondSubtract,
  multiply,
  dividend,
  divisor,
  groupedMultiply,
  groupedDivide,
  groupedSubtract,
}

final class MissingNumberQuestion {
  const MissingNumberQuestion(this.form, this.known, this.factor, this.result);

  final MissingForm form;
  final int known;
  final int factor;
  final int result;

  int get answer => switch (form) {
    MissingForm.firstAdd || MissingForm.secondAdd => result - known,
    MissingForm.firstSubtract => result + known,
    MissingForm.secondSubtract => known - result,
    MissingForm.multiply => result ~/ known,
    MissingForm.dividend => result * known,
    MissingForm.divisor => known ~/ result,
    MissingForm.groupedMultiply => (result ~/ factor) - known,
    MissingForm.groupedDivide => (result * factor) - known,
    MissingForm.groupedSubtract => known - (result ~/ factor),
  };

  String expression(String placeholder) {
    final a = _shown(known);
    final b = _shown(factor);
    return switch (form) {
      MissingForm.firstAdd => '$placeholder + $a',
      MissingForm.secondAdd => '$a + $placeholder',
      MissingForm.firstSubtract => '$placeholder − $a',
      MissingForm.secondSubtract => '$a − $placeholder',
      MissingForm.multiply => '$a × $placeholder',
      MissingForm.dividend => '$placeholder ÷ $a',
      MissingForm.divisor => '$a ÷ $placeholder',
      MissingForm.groupedMultiply => '($a + $placeholder) × $b',
      MissingForm.groupedDivide => '($a + $placeholder) ÷ $b',
      MissingForm.groupedSubtract => '($a − $placeholder) × $b',
    };
  }

  static String _shown(int value) => value < 0 ? '(−${-value})' : '$value';
  String solved() => expression(_shown(answer));
}

final class MissingNumberDeck {
  MissingNumberDeck({required int seed, required MissingNumberTier tier})
    : tier = tier,
      questions = _generate(seed, tier);

  const MissingNumberDeck.practice()
    : tier = MissingNumberTier.advanced,
      questions = const [
        MissingNumberQuestion(MissingForm.secondSubtract, 12, 1, 5),
        MissingNumberQuestion(MissingForm.divisor, 42, 1, 7),
        MissingNumberQuestion(MissingForm.groupedMultiply, 6, 3, 12),
      ];

  static const gameId = 'MAT07';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final MissingNumberTier tier;
  final List<MissingNumberQuestion> questions;

  static List<MissingNumberQuestion> _generate(
    int seed,
    MissingNumberTier tier,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final forms = switch (tier) {
      MissingNumberTier.starter => MissingForm.values.take(4).toList(),
      MissingNumberTier.standard => MissingForm.values.take(7).toList(),
      MissingNumberTier.advanced => MissingForm.values.toList(),
    };
    random.shuffle(forms);
    final startsNegative = random.next(2);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _question(
          random,
          tier,
          forms[round % forms.length],
          tier.signed && round % 2 == startsNegative,
        ),
    ]);
  }

  static MissingNumberQuestion _question(
    SeededRandom random,
    MissingNumberTier tier,
    MissingForm form,
    bool isNegative,
  ) {
    final factor = 2 + random.next(tier == MissingNumberTier.advanced ? 11 : 7);
    final positive = 1 + random.next(tier.maximum);
    final answer = isNegative ? -positive : positive;
    final base = 1 + random.next(tier.maximum);
    var known = tier.signed && random.next(2) == 0 ? -base : base;
    if (tier == MissingNumberTier.starter &&
        form == MissingForm.firstSubtract) {
      known = 1 + random.next(positive);
    }
    if (tier == MissingNumberTier.starter &&
        form == MissingForm.secondSubtract) {
      known = positive + base;
    }
    return switch (form) {
      MissingForm.firstAdd || MissingForm.secondAdd => MissingNumberQuestion(
        form,
        known,
        1,
        known + answer,
      ),
      MissingForm.firstSubtract => MissingNumberQuestion(
        form,
        known,
        1,
        answer - known,
      ),
      MissingForm.secondSubtract => MissingNumberQuestion(
        form,
        known,
        1,
        known - answer,
      ),
      MissingForm.multiply => MissingNumberQuestion(
        form,
        factor,
        1,
        factor * answer,
      ),
      MissingForm.dividend => MissingNumberQuestion(
        form,
        factor,
        1,
        (isNegative ? -1 : 1) * (1 + random.next(tier.maximum ~/ factor)),
      ),
      MissingForm.divisor => MissingNumberQuestion(
        form,
        answer * factor,
        1,
        factor,
      ),
      MissingForm.groupedMultiply => MissingNumberQuestion(
        form,
        known,
        factor,
        (known + answer) * factor,
      ),
      MissingForm.groupedDivide => MissingNumberQuestion(
        form,
        factor * known - answer,
        factor,
        known,
      ),
      MissingForm.groupedSubtract => MissingNumberQuestion(
        form,
        known,
        factor,
        (known - answer) * factor,
      ),
    };
  }
}

final class MissingNumberRun implements RoundRun {
  MissingNumberRun(this.deck);

  static const scoreVersion = 1;
  static const negativeAction = '~';
  static const eraseAction = 'x';
  static const checkAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final MissingNumberDeck deck;
  var _round = 0;
  var _hits = 0;
  var _reviewing = false;
  var _draft = '';
  var _negative = false;

  MissingNumberQuestion get question => deck.questions[round];
  String get draft => _negative && _draft != '0' ? '−$_draft' : _draft;
  int? get answer {
    final number = int.tryParse(_draft);
    return number == null || !_negative ? number : -number;
  }

  bool get allowNegative => deck.tier.signed;
  int get hits => _hits;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.questions.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && answer == question.answer;
  @override
  int get points => (100 * hits / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    return switch (action) {
      negativeAction => allowNegative,
      eraseAction => _draft.isNotEmpty || _negative,
      checkAction => _draft.isNotEmpty,
      _ =>
        action.length == 1 &&
            action.codeUnitAt(0) >= 48 &&
            action.codeUnitAt(0) <= 57 &&
            _draft.length < 3 &&
            _draft != '0',
    };
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _draft = '';
        _negative = false;
        _reviewing = false;
      case negativeAction:
        _negative = !_negative;
      case eraseAction:
        if (_draft.isEmpty) {
          _negative = false;
        } else {
          _draft = _draft.substring(0, _draft.length - 1);
        }
      case checkAction:
        _reviewing = true;
        if (correct) _hits++;
      default:
        _draft += action;
    }
    return true;
  }
}
