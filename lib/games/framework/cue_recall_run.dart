import 'choice_run.dart';

/// A single ordered challenge with an independently presented response bank.
final class CueRecallRound<T> {
  const CueRecallRound(this.pad, this.cues);

  final List<T> pad;
  final List<T> cues;
}

enum CueRecallPhase { show, recall, review }

/// Tracks presented cue boundaries and accepted response actions.
class CueRecallRun<T> implements RoundRun {
  CueRecallRun(this.rounds);

  static const advanceAction = ChoiceRun.advanceAction;
  static const nextCue = '>';
  static const undoAction = 'u';
  static const submitAction = 's';

  final List<CueRecallRound<T>> rounds;
  final _answer = <T>[];
  var _phase = CueRecallPhase.show;
  var _round = 0;
  var _cue = 0;
  var _hits = 0;
  var _perfect = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => rounds.length;
  @override
  bool get reviewing => phase == CueRecallPhase.review;
  @override
  bool get correct => reviewing && roundHits == puzzle.cues.length;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * hits / opportunities).round();

  int get cueIndex => _cue;
  int get hits => _hits;
  int get perfect => _perfect;
  CueRecallPhase get phase => _phase;
  CueRecallRound<T> get puzzle => rounds[round];
  List<T> get expectedOrder => puzzle.cues;
  T get currentCue => puzzle.cues[cueIndex];
  List<T> get answer => List.unmodifiable(_answer);
  int get opportunities =>
      rounds.fold(0, (sum, round) => sum + round.cues.length);
  int get roundHits {
    final expected = expectedOrder;
    return _answer.indexed.where((pair) => pair.$2 == expected[pair.$1]).length;
  }

  @override
  bool canApply(String action) {
    if (phase == CueRecallPhase.show) return action == nextCue;
    if (reviewing) return action == advanceAction && !complete;
    if (action == undoAction) return _answer.isNotEmpty;
    if (action == submitAction) return _answer.length == puzzle.cues.length;
    final index = int.tryParse(action);
    return index != null &&
        index >= 0 &&
        index < puzzle.pad.length &&
        action == '$index' &&
        _answer.length < puzzle.cues.length;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case nextCue:
        if (_cue + 1 == puzzle.cues.length) {
          _phase = CueRecallPhase.recall;
        } else {
          _cue++;
        }
      case advanceAction:
        _round++;
        _cue = 0;
        _answer.clear();
        _phase = CueRecallPhase.show;
      case undoAction:
        _answer.removeLast();
      case submitAction:
        _phase = CueRecallPhase.review;
        _hits += roundHits;
        if (correct) _perfect++;
      default:
        _answer.add(puzzle.pad[int.parse(action)]);
    }
    return true;
  }
}
