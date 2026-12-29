import 'reference_session.dart';

abstract interface class ChoiceQuestion {
  int get answerIndex;
  int get optionCount;
}

abstract interface class RoundRun {
  int get round;
  int get roundCount;
  int get points;
  bool get reviewing;
  bool get correct;
  bool get complete;
  bool canApply(String action);
  bool apply(String action);
}

abstract interface class RoundCheckpoint<R extends RoundRun>
    implements MeasuredReferenceSession {
  int get seed;
  int get tierIndex;
  @override
  int get activeMs;
  bool get canEdit;
  R replay();
}

/// A run that knows how every finished round went, also after a restart.
abstract interface class MarkedRun {
  /// Whether each answered round was right, oldest first.
  List<bool> get marks;
}

/// Keeps one observable grade per question across practice and scored decks.
class ChoiceRun<Q extends ChoiceQuestion> implements RoundRun, MarkedRun {
  ChoiceRun(this._questions);

  static const advanceAction = '-';
  final List<Q> _questions;
  int _round = 0;
  int? _selected;
  int _correct = 0;
  final _marks = <bool>[];

  @override
  int get round => _round;
  @override
  int get roundCount => _questions.length;
  Q get puzzle => _questions[_round];
  int? get selected => _selected;
  @override
  bool get reviewing => _selected != null;
  @override
  bool get correct => _selected == puzzle.answerIndex;
  int get totalCorrect => _correct;

  @override
  List<bool> get marks => List.unmodifiable(_marks);
  @override
  bool get complete => reviewing && _round == _questions.length - 1;
  @override
  int get points => (100 * _correct / _questions.length).round();

  bool _canAnswer(int choice) =>
      !reviewing && choice >= 0 && choice < puzzle.optionCount;

  bool answer(int choice) {
    if (!_canAnswer(choice)) return false;
    _selected = choice;
    if (correct) _correct++;
    _marks.add(correct);
    return true;
  }

  bool advance() {
    if (!reviewing || complete) return false;
    _selected = null;
    _round++;
    return true;
  }

  @override
  bool canApply(String action) {
    if (action == advanceAction) return reviewing && !complete;
    final choice = _choice(action);
    return choice != null && _canAnswer(choice);
  }

  @override
  bool apply(String action) {
    if (action == advanceAction) return advance();
    final choice = _choice(action);
    return choice != null && answer(choice);
  }

  static int? _choice(String action) {
    if (action.length != 1) return null;
    final choice = int.tryParse(action, radix: 20);
    return choice?.toRadixString(20) == action ? choice : null;
  }
}
