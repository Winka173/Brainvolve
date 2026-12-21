import 'choice_run.dart';
import 'seeded_random.dart';

/// Self-paced play is scored separately from timed play and never compared.
/// [extended] is timed play with every window 1.5 times longer. It is scored
/// and stored apart from [timed], so the two never share a personal best.
enum TimedChoiceMode { untimed, timed, extended }

/// One rapid decision with a fixed set of answers.
abstract interface class TimedTrial {
  int get optionCount;
  int get answerIndex;

  /// How long the item stays answerable in timed play.
  int get windowMs;
}

typedef TimedResponse = ({int? answer, int expected, int? responseMs});

/// Blocks of rapid decisions timed with the active training clock.
///
/// A block starts with [showAction]. Each answer, or [expireAction] once the
/// window has passed in timed play, reveals the next item at the same instant.
/// Response time runs from that instant to the answer, so review screens and
/// pauses never count.
class TimedChoiceRun<T extends TimedTrial> implements RoundRun {
  TimedChoiceRun(List<List<T>> blocks, this.mode)
    : blocks = List.unmodifiable(blocks.map(List<T>.unmodifiable));

  static const showAction = '!';
  static const expireAction = '~';
  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  final List<List<T>> blocks;
  final TimedChoiceMode mode;
  final _responses = <TimedResponse>[];
  final _all = <TimedResponse>[];
  var _round = 0;
  var _index = 0;
  var _showing = false;
  var _reviewing = false;
  int activeMs = 0;
  int shownAt = 0;

  bool get timed => mode != TimedChoiceMode.untimed;

  /// The current item's answer window under this run's pace.
  int get windowMs => mode == TimedChoiceMode.extended
      ? problem.windowMs * 3 ~/ 2
      : problem.windowMs;
  bool get showing => _showing && !reviewing;
  List<T> get block => blocks[round];
  T get problem => block[_index];
  int get index => _index;
  List<TimedResponse> get blockResponses => List.unmodifiable(_responses);
  List<TimedResponse> get responses => List.unmodifiable(_all);
  int get questionCount => blocks.fold(0, (sum, block) => sum + block.length);
  int get correctCount =>
      _all.where((item) => item.answer == item.expected).length;
  int get timeouts => _all.where((item) => item.answer == null).length;
  int get wrong => _all.length - correctCount - timeouts;
  int get remainingMs => (shownAt + windowMs - activeMs).clamp(0, windowMs);

  /// Median response time of correct answers, or null before any.
  int? get medianMs {
    final times = [
      for (final item in _all)
        if (item.answer == item.expected) item.responseMs!,
    ]..sort();
    if (times.isEmpty) return null;
    final middle = times.length ~/ 2;
    return times.length.isOdd
        ? times[middle]
        : ((times[middle - 1] + times[middle]) / 2).round();
  }

  @override
  int get round => _round;
  @override
  int get roundCount => blocks.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct =>
      reviewing && _responses.every((item) => item.answer == item.expected);
  @override
  int get points => (100 * correctCount / questionCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (!showing) return action == showAction;
    if (action == expireAction) return timed;
    if (action.length != 1) return false;
    final choice = int.tryParse(action, radix: 20);
    return choice != null &&
        choice.toRadixString(20) == action &&
        choice < problem.optionCount;
  }

  /// Applies [action] at [measuredMs] on the active clock, enforcing deadlines.
  bool applyAt(String action, int measuredMs) {
    if (measuredMs < activeMs || !canApply(action)) return false;
    if (timed && showing) {
      final expired = measuredMs >= shownAt + windowMs;
      if (expired != (action == expireAction)) return false;
    }
    activeMs = measuredMs;
    return apply(action);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case showAction:
        _showing = true;
        shownAt = activeMs;
      case advanceAction:
        _round++;
        _index = 0;
        _showing = false;
        _reviewing = false;
        _responses.clear();
      case expireAction:
        _record(null);
      default:
        _record(int.parse(action, radix: 20));
    }
    return true;
  }

  /// The latest graded round ran out of time (no answer given).
  bool get lastExpired =>
      _responses.isNotEmpty && _responses.last.answer == null;

  void _record(int? answer) {
    final response = (
      answer: answer,
      expected: problem.answerIndex,
      responseMs: answer == null ? null : activeMs - shownAt,
    );
    _responses.add(response);
    _all.add(response);
    if (_index + 1 == block.length) {
      _reviewing = true;
    } else {
      _index++;
      shownAt = activeMs;
    }
  }
}

/// Equal counts of [categories] over [items] with no run longer than [maxRun].
///
/// Draws weighted by the remaining counts, retries a bounded number of times,
/// and falls back to always taking the largest remaining category.
List<int> balancedOrder(
  SeededRandom random,
  int items,
  int categories, {
  int maxRun = 2,
}) {
  List<int>? attempt(bool greedy) {
    final left = [
      for (var c = 0; c < categories; c++)
        items ~/ categories + (c < items % categories ? 1 : 0),
    ];
    final order = <int>[];
    while (order.length < items) {
      final allowed = [
        for (var c = 0; c < categories; c++)
          if (left[c] > 0 &&
              !(order.length >= maxRun &&
                  order.sublist(order.length - maxRun).every((v) => v == c)))
            c,
      ];
      if (allowed.isEmpty) return null;
      int pick;
      if (greedy) {
        pick = allowed.reduce((a, b) => left[b] > left[a] ? b : a);
      } else {
        var ticket = random.next(allowed.fold(0, (sum, c) => sum + left[c]));
        pick = allowed.firstWhere((c) => (ticket -= left[c]) < 0);
      }
      left[pick]--;
      order.add(pick);
    }
    return order;
  }

  for (var tries = 0; tries < 20; tries++) {
    final order = attempt(false);
    if (order != null) return order;
  }
  return attempt(true)!;
}
