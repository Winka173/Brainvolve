import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum DivisionMasterTier {
  starter(8, 2, 9, 12, 0),
  standard(10, 3, 15, 24, 5),
  advanced(12, 7, 29, 85, 8);

  const DivisionMasterTier(
    this.rounds,
    this.minimumDivisor,
    this.maximumDivisor,
    this.maximumQuotient,
    this.nonzeroRemainders,
  );

  final int rounds;
  final int minimumDivisor;
  final int maximumDivisor;
  final int maximumQuotient;
  final int nonzeroRemainders;

  bool get requestsRemainders => nonzeroRemainders > 0;
}

final class DivisionQuestion {
  const DivisionQuestion(this.dividend, this.divisor, this.requestsRemainder)
    : assert(divisor > 0);

  final int dividend;
  final int divisor;
  final bool requestsRemainder;

  int get quotient => dividend ~/ divisor;
  int get remainder => dividend % divisor;
}

final class DivisionMasterDeck {
  DivisionMasterDeck({required int seed, required DivisionMasterTier tier})
    : questions = _generate(seed, tier);

  const DivisionMasterDeck.practice()
    : questions = const [
        DivisionQuestion(42, 7, false),
        DivisionQuestion(43, 7, true),
        DivisionQuestion(4, 9, true),
      ];

  static const gameId = 'MAT04';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<DivisionQuestion> questions;

  static List<DivisionQuestion> _generate(int seed, DivisionMasterTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final bases = [
      for (
        var divisor = tier.minimumDivisor;
        divisor <= tier.maximumDivisor;
        divisor++
      )
        for (
          var quotient = tier == DivisionMasterTier.starter ? 2 : 1;
          quotient <= tier.maximumQuotient;
          quotient++
        )
          (divisor, quotient),
    ];
    random.shuffle(bases);
    final numberWithZeroQuotient = tier == DivisionMasterTier.advanced ? 1 : 0;
    final picked = bases.take(tier.rounds - numberWithZeroQuotient).toList();
    final questions = <DivisionQuestion>[
      for (final (index, (divisor, quotient)) in picked.indexed)
        DivisionQuestion(
          divisor * quotient +
              (index < tier.nonzeroRemainders - numberWithZeroQuotient
                  ? 1 + random.next(divisor - 1)
                  : 0),
          divisor,
          tier.requestsRemainders,
        ),
    ];
    if (numberWithZeroQuotient > 0) {
      final divisor =
          tier.minimumDivisor +
          random.next(tier.maximumDivisor - tier.minimumDivisor + 1);
      questions.add(
        DivisionQuestion(1 + random.next(divisor - 1), divisor, true),
      );
    }
    random.shuffle(questions);
    return List.unmodifiable(questions);
  }
}

enum DivisionField { quotient, remainder }

final class DivisionMasterRun implements RoundRun {
  DivisionMasterRun(this.deck);

  static const scoreVersion = 1;
  static const quotientAction = 'q';
  static const remainderAction = 'r';
  static const eraseAction = 'x';
  static const checkAction = '=';
  static const skipAction = 's';
  static const advanceAction = ChoiceRun.advanceAction;

  final DivisionMasterDeck deck;
  var _round = 0;
  var _wins = 0;
  var _quotientsRight = 0;
  var _remaindersRight = 0;
  var _skipped = 0;
  var _field = DivisionField.quotient;
  var _quotient = '';
  var _remainder = '';
  var _reviewing = false;
  var _skip = false;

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
      reviewing &&
      !_skip &&
      quotient == question.quotient &&
      (!question.requestsRemainder || remainder == question.remainder);
  @override
  int get points => (100 * _wins / roundCount).round();

  DivisionQuestion get question => deck.questions[round];
  DivisionField get field => _field;
  String get quotientDraft => _quotient;
  String get remainderDraft => _remainder;
  int? get quotient => int.tryParse(_quotient);
  int? get remainder => int.tryParse(_remainder);
  bool get skipped => _skip;
  int get wins => _wins;
  int get quotientsRight => _quotientsRight;
  int get remaindersRight => _remaindersRight;
  int get skippedCount => _skipped;
  int get totalRemainders =>
      deck.questions.where((question) => question.requestsRemainder).length;

  String get _draft => field == DivisionField.quotient ? _quotient : _remainder;
  int get _lengthLimit => field == DivisionField.quotient ? 3 : 2;

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    return switch (action) {
      quotientAction => field != DivisionField.quotient,
      remainderAction =>
        question.requestsRemainder && field != DivisionField.remainder,
      eraseAction => _draft.isNotEmpty,
      skipAction => true,
      checkAction =>
        _quotient.isNotEmpty &&
            (!question.requestsRemainder || _remainder.isNotEmpty),
      _ =>
        action.length == 1 &&
            action.codeUnitAt(0) >= 48 &&
            action.codeUnitAt(0) <= 57 &&
            _draft.length < _lengthLimit &&
            _draft != '0',
    };
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _field = DivisionField.quotient;
        _quotient = '';
        _remainder = '';
        _reviewing = false;
        _skip = false;
      case quotientAction:
        _field = DivisionField.quotient;
      case remainderAction:
        _field = DivisionField.remainder;
      case eraseAction:
        _setDraft(_draft.substring(0, _draft.length - 1));
      case skipAction:
        _skip = true;
        _skipped++;
        _reviewing = true;
      case checkAction:
        _reviewing = true;
        if (quotient == question.quotient) _quotientsRight++;
        if (question.requestsRemainder && remainder == question.remainder) {
          _remaindersRight++;
        }
        if (correct) _wins++;
      default:
        _setDraft(_draft + action);
    }
    return true;
  }

  void _setDraft(String value) {
    if (field == DivisionField.quotient) {
      _quotient = value;
    } else {
      _remainder = value;
    }
  }
}
