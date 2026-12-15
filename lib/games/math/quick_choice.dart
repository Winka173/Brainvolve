import '../framework/choice_run.dart';

/// A multiple-choice maths question with numeric or text options.
final class QuickQuestion implements ChoiceQuestion {
  QuickQuestion(List<String> options, this.answerIndex, {this.data = const []})
    : options = List.unmodifiable(options);

  final List<String> options;
  @override
  final int answerIndex;

  /// Game-specific numbers for drawing the prompt (dots, operands...).
  final List<int> data;

  @override
  int get optionCount => options.length;
}

/// Shared run for the quick maths choice games.
class QuickChoiceRun extends ChoiceRun<QuickQuestion> {
  QuickChoiceRun(super.questions);

  static const scoreVersion = 1;
}
