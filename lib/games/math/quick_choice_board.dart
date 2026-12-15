import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import 'quick_choice.dart';

/// Heading, the game's prompt, and the option buttons (marked after
/// grading) for the quick maths choice games.
List<Widget> quickChoiceBoard(
  BuildContext context,
  QuickChoiceRun run,
  ValueChanged<String>? act, {
  required String heading,
  required Widget prompt,
  String Function(int index, String option)? optionLabel,
}) {
  final copy = AppLocalizations.of(context);
  final q = run.puzzle;
  final input = run.reviewing ? null : act;
  return [
    Semantics(
      liveRegion: true,
      child: ChoiceHeading(
        run.reviewing
            ? (run.correct ? copy.quickChoiceRight : copy.quickChoiceWrong)
            : heading,
      ),
    ),
    const SizedBox(height: 10),
    prompt,
    const SizedBox(height: 12),
    LayoutBuilder(
      builder: (context, limits) {
        final columns = limits.maxWidth >= 420 ? q.optionCount.clamp(1, 4) : 2;
        final width = (limits.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, option) in q.options.indexed)
              ChoiceMark(
                reviewing: run.reviewing,
                answer: i == q.answerIndex,
                chosen: i == run.selected,
                child: SizedBox(
                  width: width,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed:
                        input != null && run.canApply(i.toRadixString(20))
                        ? () => input(i.toRadixString(20))
                        : null,
                    child: Text(
                      optionLabel?.call(i, option) ?? option,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  ];
}
