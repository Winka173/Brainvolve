import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import 'language_choice.dart';

/// The direction words of [language] are read in, whatever the app's is.
TextDirection wordDirection(WordLanguage language) =>
    language.script == LanguageScript.arabic
    ? TextDirection.rtl
    : TextDirection.ltr;

/// [text] in the content language, kept whole inside a sentence of the app's
/// language when the two are read in opposite directions.
String isolated(BuildContext context, LanguageChoiceRun run, String text) =>
    wordDirection(run.language!) == Directionality.of(context)
    ? text
    : '\u2068$text\u2069';

/// A round of the "which word" games: the content language first, then
/// [shown] on the panel and the choices under it.
PlayRound languagePick(
  BuildContext context,
  LanguageChoiceRun run,
  ValueChanged<String>? act, {
  required String prompt,

  /// Only asked for once there is a content language.
  required ({
    String shown,
    String? solved,
    List<String> choices,
    int answer,
    String why,
  })
  Function()
  question,
  String? note,
  String Function()? title,
  bool reading = false,
}) {
  final copy = AppLocalizations.of(context);
  final language = run.language;
  if (language == null) {
    return PlayRound(
      ask: PlayAsk(copy.languageContentPrompt),
      minBoard: 220,
      board: BufferedRoundInput(
        run: run,
        send: act,
        builder: (context, submit) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              child: ContentLanguagePicker(
                prompt: false,
                onPick: (language) => submit(language.action),
              ),
            ),
          ),
        ),
      ),
    );
  }
  final (:shown, :solved, :choices, :answer, :why) = question();
  final ask = title == null
      ? PlayAsk(prompt, note: note)
      : PlayAsk(isolated(context, run, title()), note: prompt);
  return pickRound(
    context,
    ask: ask,
    right: PlayAsk(copy.languageChoiceCorrect, note: why),
    wrong: PlayAsk(copy.languageChoiceIncorrect, note: why),
    said: why,
    board: PlayPick(
      run: run,
      send: act,
      count: choices.length,
      answer: answer,
      selected: run.selected,
      action: LanguageChoiceRun.answerAction,
      label: (index) => '${index + 1}. ${choices[index]}',
      text: (index) => choices[index],
      textDirection: wordDirection(language),
      stimulus: PlayStimulus.text(
        run.reviewing ? solved ?? shown : shown,
        reserve: [shown, ?solved],
        direction: wordDirection(language),
        reading: reading,
        label: reading ? null : copy.languageWord(shown),
      ),
    ),
  );
}
