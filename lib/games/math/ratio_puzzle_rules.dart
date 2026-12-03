import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'exact_fraction.dart';

enum RatioPuzzleTier {
  starter(5, 2),
  standard(7, 4),
  advanced(8, 4);

  const RatioPuzzleTier(this.rounds, this.forms);
  final int rounds;
  final int forms;
}

enum RatioPuzzleForm { equivalent, split, mapDistance, mapLength }

final class RatioPuzzleBoard {
  const RatioPuzzleBoard(this.form, this.first, this.second, this.given);

  final RatioPuzzleForm form;
  final int first;
  final int second;
  final int given;

  ExactFraction get multiplier => switch (form) {
    RatioPuzzleForm.equivalent => ExactFraction(given, first),
    RatioPuzzleForm.split => ExactFraction(given, first + second),
    RatioPuzzleForm.mapDistance => ExactFraction(second, 100 * first),
    RatioPuzzleForm.mapLength => ExactFraction(100 * first, second),
  };

  List<ExactFraction> get answers => switch (form) {
    RatioPuzzleForm.equivalent => [ExactFraction(second) * multiplier],
    RatioPuzzleForm.split => [
      ExactFraction(first) * multiplier,
      ExactFraction(second) * multiplier,
    ],
    RatioPuzzleForm.mapDistance ||
    RatioPuzzleForm.mapLength => [ExactFraction(given) * multiplier],
  };
}

final class RatioPuzzleDeck {
  RatioPuzzleDeck({required int seed, required RatioPuzzleTier tier})
    : boards = _generate(seed, tier);

  const RatioPuzzleDeck.practice()
    : boards = const [
        RatioPuzzleBoard(RatioPuzzleForm.equivalent, 4, 6, 5),
        RatioPuzzleBoard(RatioPuzzleForm.split, 2, 3, 15),
      ];

  static const gameId = 'MAT18';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<RatioPuzzleBoard> boards;

  static List<RatioPuzzleBoard> _generate(int seed, RatioPuzzleTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final forms = [
      for (var round = 0; round < tier.rounds; round++)
        RatioPuzzleForm.values[round % tier.forms],
    ];
    random.shuffle(forms);
    return List.unmodifiable([
      for (final form in forms) _board(random, tier, form),
    ]);
  }

  static RatioPuzzleBoard _board(
    SeededRandom random,
    RatioPuzzleTier tier,
    RatioPuzzleForm form,
  ) {
    switch (form) {
      case RatioPuzzleForm.equivalent:
        final first =
            2 + random.next(tier == RatioPuzzleTier.advanced ? 16 : 6);
        final second = first + 1 + random.next(9);
        final given = tier == RatioPuzzleTier.starter
            ? first * (2 + random.next(5))
            : first * (2 + random.next(4)) + 1;
        return RatioPuzzleBoard(form, first, second, given);
      case RatioPuzzleForm.split:
        final first = 2 + random.next(7);
        final second = first + 1 + random.next(8);
        final given =
            (first + second) * (2 + random.next(8)) +
            (tier == RatioPuzzleTier.advanced ? 1 : 0);
        return RatioPuzzleBoard(form, first, second, given);
      case RatioPuzzleForm.mapDistance || RatioPuzzleForm.mapLength:
        const standardScales = [100, 200, 500, 1000, 1500];
        const advancedScales = [250, 750, 1250, 1750, 2500, 3500];
        final scales = tier == RatioPuzzleTier.advanced
            ? advancedScales
            : standardScales;
        final scale = scales[random.next(scales.length)];
        final given = 2 * (2 + random.next(23)) + 1;
        return RatioPuzzleBoard(form, 1, scale, given);
    }
  }
}

ExactFraction? parseRatioPuzzleAnswer(String draft) {
  final parts = draft.split('/');
  final numerator = int.tryParse(parts.first);
  final denominator = parts.length == 2 ? int.tryParse(parts.last) : 1;
  if (parts.length > 2 ||
      numerator == null ||
      denominator == null ||
      numerator <= 0 ||
      denominator <= 0) {
    return null;
  }
  return ExactFraction(numerator, denominator);
}

final class RatioPuzzleRun implements RoundRun {
  RatioPuzzleRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const slashAction = '/';
  static const eraseAction = '!';
  static const clearAction = '?';
  static const _fields = 'ab';
  static String selectAction(int index) => _fields[index];

  final RatioPuzzleDeck deck;
  final _written = ['', ''];
  var _round = 0;
  var _hits = 0;
  var _correctParts = 0;
  var _gradedParts = 0;
  var _active = 0;
  var _reviewing = false;

  RatioPuzzleBoard get board => deck.boards[round];
  int get active => _active;
  String written(int index) => _written[index];
  int get responseCount => board.form == RatioPuzzleForm.split ? 2 : 1;
  int get hits => _hits;
  int get correctParts => _correctParts;
  int get gradedParts => _gradedParts;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.boards.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && _matches() == responseCount;
  @override
  int get points => (100 * hits / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    final draft = _written[active];
    if (action == checkAction) {
      return _written
          .take(responseCount)
          .every((value) => parseRatioPuzzleAnswer(value) != null);
    }
    if (action == eraseAction || action == clearAction) return draft.isNotEmpty;
    if (action == slashAction) {
      return !draft.contains('/') && int.tryParse(draft) != null;
    }
    if (action.length != 1) return false;
    final option = _fields.indexOf(action);
    if (option >= 0) return option < responseCount && active != option;
    return draft.split('/').last.length < 6 && int.tryParse(action) != null;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _active = 0;
        _written[0] = _written[1] = '';
        _reviewing = false;
      case checkAction:
        _reviewing = true;
        final matches = _matches();
        _correctParts += matches;
        _gradedParts += responseCount;
        if (matches == responseCount) _hits++;
      case clearAction:
        _written[active] = '';
      case eraseAction:
        _written[active] = _written[active].substring(
          0,
          _written[active].length - 1,
        );
      default:
        final option = _fields.indexOf(action);
        if (option >= 0) {
          _active = option;
        } else {
          _written[active] += action;
        }
    }
    return true;
  }

  int _matches() => board.answers.indexed
      .where((entry) => parseRatioPuzzleAnswer(_written[entry.$1]) == entry.$2)
      .length;
}
