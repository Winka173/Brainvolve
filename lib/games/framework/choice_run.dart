import 'reference_session.dart';

abstract interface class ChoiceQuestion {
  int get answerIndex;
  int get optionCount;
}

abstract interface class ChoiceCheckpoint<Q extends ChoiceQuestion>
    implements MeasuredReferenceSession {
  int get seed;
  int get tierIndex;
  @override
  int get activeMs;
  ChoiceRun<Q> replay();
}

/// Keeps one observable grade per question across practice and scored decks.
class ChoiceRun<Q extends ChoiceQuestion> {
  ChoiceRun(this._questions);

  static const advanceAction = '-';
  final List<Q> _questions;
  int _round = 0;
  int? _selected;
  int _correct = 0;

  int get round => _round;
  int get roundCount => _questions.length;
  Q get puzzle => _questions[_round];
  int? get selected => _selected;
  bool get reviewing => _selected != null;
  bool get correct => _selected == puzzle.answerIndex;
  int get totalCorrect => _correct;
  bool get complete => reviewing && _round == _questions.length - 1;
  int get points => (100 * _correct / _questions.length).round();

  bool answer(int choice) {
    if (reviewing || choice < 0 || choice >= puzzle.optionCount) return false;
    _selected = choice;
    if (correct) _correct++;
    return true;
  }

  bool advance() {
    if (!reviewing || complete) return false;
    _selected = null;
    _round++;
    return true;
  }

  bool apply(String action) {
    if (action == advanceAction) return advance();
    final choice = int.tryParse(action);
    return action.length == 1 && choice != null && answer(choice);
  }
}
